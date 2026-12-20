-- Pactolus: Resolver. Reads Midas and Auctionator through their public APIs only and decides
-- which price a routed request gets.
local addonName, ns = ...

local R = {}
ns.Resolver = R

local floor, max = math.floor, math.max

-- Auctionator's contract: an age is a whole number of days, nil when older than this
R.MAX_AGE = 21

local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return a end
    return nil
end

---------------------------------------------------------------------------
-- Items that can never be listed
---------------------------------------------------------------------------
-- Quest items, keys and soulbound items (Hearthstone, crafted bind-on-pickup gear, Transformative Cocoon ...) are never on
-- the auction house, so neither Midas nor Auctionator has a price for them. They are not an addon's gap, so they stay out
-- of the list of items Midas had no price for. Their lookups are still answered the normal way: nothing is hidden.
-- The rule is Auctionator's own (Utilities/IsBound): a bind type other than None, On Equip and On Use means bound.
-- Both facts are fixed properties of the item, read once per item. The class needs no server answer; the bind type needs
-- the item cached, so an item the client does not know yet is asked to load once and judged next time.
-- A single item that became bound (a bind-on-equip piece that was put on) cannot be known from an ID or a link; for the
-- player's own copies R.OwnedBoundIDs (below) answers that when the misses list is built.
local NEVER_CLASSES = { [12] = true, [13] = true } -- Enum.ItemClass.Questitem, Enum.ItemClass.Key
local LISTABLE_BIND = { [0] = true, [2] = true, [3] = true } -- None, On Equip, On Use
local BIND_TYPE_RETURN = 14 -- the 14th return of GetItemInfo (Auctionator's Constants.ITEM_INFO.BIND_TYPE)
local neverCache, neverCount = {}, 0
local loadAsked = {}

local function remember(id, never)
    if neverCount >= 20000 then neverCache, neverCount = {}, 0 end
    neverCache[id], neverCount = never, neverCount + 1
    return never
end

function R.NeverListed(id)
    if type(id) ~= "number" then return false end
    local known = neverCache[id]
    if known ~= nil then return known end
    local C = _G.C_Item
    if not (C and C.GetItemInfoInstant) then return false end
    local ok, _, _, _, _, _, classID = pcall(C.GetItemInfoInstant, id)
    if not ok or type(classID) ~= "number" then return false end
    if NEVER_CLASSES[classID] then return remember(id, true) end
    local getInfo = C.GetItemInfo or rawget(_G, "GetItemInfo")
    if type(getInfo) == "function" then
        local results = { pcall(getInfo, id) }
        local bind = results[1] and results[BIND_TYPE_RETURN + 1]
        if type(bind) == "number" then return remember(id, not LISTABLE_BIND[bind]) end
    end
    if not loadAsked[id] and C.RequestLoadItemDataByID then
        loadAsked[id] = true
        pcall(C.RequestLoadItemDataByID, id)
    end
    return false
end

-- Items the player owns that are bound right now: equipped pieces and bag contents. A bind-on-equip item that was put
-- on (or picked up as a bound copy) is bound for good, but its ID still says "On Equip", so NeverListed cannot know.
-- The bag and equipment scan is a few dozen reads, so it runs when the misses list is built, never per price lookup.
-- Returns a set { [itemID] = true }; empty when the game's item APIs are missing.
local LAST_EQUIPPED_SLOT = 19 -- INVSLOT_LAST_EQUIPPED
function R.OwnedBoundIDs()
    local set = {}
    local C, CC, IL = _G.C_Item, _G.C_Container, _G.ItemLocation
    if not (C and C.IsBound and C.GetItemID and type(IL) == "table") then return set end
    local function visit(loc)
        if not loc then return end
        if C.DoesItemExist then
            local okExists, exists = pcall(C.DoesItemExist, loc)
            if okExists and not exists then return end
        end
        local okID, id = pcall(C.GetItemID, loc)
        if not okID or type(id) ~= "number" or set[id] then return end
        local okBound, bound = pcall(C.IsBound, loc)
        if okBound and bound then set[id] = true end
    end
    if IL.CreateFromEquipmentSlot then
        for slot = 1, LAST_EQUIPPED_SLOT do
            local ok, loc = pcall(IL.CreateFromEquipmentSlot, IL, slot)
            if ok then visit(loc) end
        end
    end
    if CC and CC.GetContainerNumSlots and IL.CreateFromBagAndSlot then
        local lastBag = (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) + 1 -- backpack, the bags, and the reagent bag if any
        for bag = 0, lastBag do
            local okSlots, slots = pcall(CC.GetContainerNumSlots, bag)
            if okSlots and type(slots) == "number" then
                for slot = 1, slots do
                    local ok, loc = pcall(IL.CreateFromBagAndSlot, IL, bag, slot)
                    if ok then visit(loc) end
                end
            end
        end
    end
    return set
end

---------------------------------------------------------------------------
-- Midas
---------------------------------------------------------------------------

-- the MidasAPI table when Midas is loaded and has its saved data (READY), else nil
function R.Midas()
    local api = rawget(_G, "MidasAPI")
    if type(api) ~= "table" then return nil end
    if type(api.IsReady) == "function" then
        local ok, ready = pcall(api.IsReady)
        if not (ok and ready) then return nil end
    end
    return api
end

-- epoch time of Midas' own last full scan, or nil (not ready, never scanned, or an API without it)
function R.LastScan()
    local api = R.Midas()
    if not api or type(api.GetLastScanTime) ~= "function" then return nil end
    local t = safe(api.GetLastScanTime)
    if type(t) == "number" and t > 0 then return t end
    return nil
end

-- The average price of the cheapest N units on the auction house, from Midas' offer book (its last full scan), where N is
-- the depthUnits setting. Fewer than N listed: the average of what is listed. nil when there is no usable book: not a
-- plain item ID (a suffix variant has no book of its own), no book, or one older than staleDays.
function R.DepthPrice(api, itemID)
    if type(itemID) ~= "number" then return nil end
    local d = safe(api.GetDepth, itemID)
    if type(d) ~= "table" or type(d.levels) ~= "table" then return nil end
    local db, D = ns.db, ns.DEFAULTS
    local limit = (db and db.staleDays or D.staleDays) * 86400
    if type(d.ts) ~= "number" or time() - d.ts > limit then return nil end
    local want = (db and db.depthUnits) or D.depthUnits
    local units, cost = 0, 0
    for _, level in ipairs(d.levels) do
        local price, qty = level.price, level.qty
        if type(price) ~= "number" or price <= 0 or type(qty) ~= "number" or qty < 1 then return nil end
        local take = math.min(qty, want - units)
        units, cost = units + take, cost + take * price
        if units >= want then break end
    end
    if units < 1 then return nil end
    return cost / units
end

-- copper (integer) or nil
function R.MidasPrice(api, itemID, metric)
    local price
    if metric == "fair" then
        price = safe(api.GetFairPrice, itemID)
    elseif metric == "live" then
        local live = safe(api.GetLivePrice, itemID)
        if type(live) ~= "table" then live = nil end
        -- current == false: a later scan overtook the reading, and Midas' own current price is the newer one
        if live and live.current ~= false then price = live.low end
        if type(price) ~= "number" then price = safe(api.GetCurrentPrice, itemID) end
        if type(price) ~= "number" and live then price = live.low end
    elseif metric == "depth" then
        price = R.DepthPrice(api, itemID)
        if type(price) ~= "number" then price = safe(api.GetCurrentPrice, itemID) end
    elseif metric == "quick" then
        price = safe(api.GetQuickSellPrice, itemID)
        if type(price) ~= "number" then price = safe(api.GetCurrentPrice, itemID) end
    else
        price = safe(api.GetCurrentPrice, itemID)
    end
    if type(price) == "number" and price > 0 then return floor(price) end
    return nil
end

-- whole days since Midas last saw the item on the auction house, or nil when unknown.
-- Midas' own "last seen" (GetMarketInfo) is the midnight that starts the day of its newest daily row, so it rounds
-- the same way Auctionator's day count does: a scan at 23:00 reads "1 day" at 01:00 the next morning. When that
-- says a day or more, Midas' exact scan times are asked (GetIntraday, own scans, exact to the second) and the age
-- is counted from the newest of those instead: data from a few hours ago is 0 days old, as it should be.
function R.MidasAge(api, itemID)
    local seen
    local info = safe(api.GetMarketInfo, itemID)
    if type(info) == "table" and type(info.lastSeen) == "number" then seen = info.lastSeen end
    local live = safe(api.GetLivePrice, itemID)
    if type(live) == "table" and type(live.time) == "number" and (not seen or live.time > seen) then
        seen = live.time
    end
    if not seen then return nil end
    local now = time()
    local age = max(0, floor((now - seen) / 86400))
    if age >= 1 and type(api.GetIntraday) == "function" then
        -- only points newer than `age` whole days ago can lower the age, so only those are asked for
        local points = safe(api.GetIntraday, itemID, age * 24)
        local last = type(points) == "table" and points[#points] or nil
        if type(last) == "table" and type(last.time) == "number" and last.time > seen then
            age = max(0, floor((now - last.time) / 86400))
        end
    end
    return age
end

-- An upper bound on the age: whole days since the midnight that starts the day of Midas' newest daily row (its own
-- "last seen"), from one call. The exact age (MidasAge) can only be lower, so an item that is fresh by this count is
-- fresh. nil when Midas has no such day.
function R.MidasCoarseAge(api, itemID)
    local info = safe(api.GetMarketInfo, itemID)
    if type(info) == "table" and type(info.lastSeen) == "number" then
        return max(0, floor((time() - info.lastSeen) / 86400))
    end
    return nil
end

---------------------------------------------------------------------------
-- Auctionator (the original functions, saved by Wrapper.lua; our own callerID)
---------------------------------------------------------------------------
-- A lookup target is a plain item ID, or a table from R.ResolveLink:
--   { id = baseItemID, key = what Midas is asked ("gr:<id>:<suffix>" for a suffix variant), link = the item link }
-- A variant is asked from Auctionator by its link, so it answers for that variant (and falls back to the base item).
local function target(t)
    if type(t) == "table" then return t end
    return { id = t, key = t }
end

function R.AuctionatorPrice(item)
    local t = target(item)
    local price
    if t.variant and t.link then
        price = safe(ns.orig and ns.orig.GetAuctionPriceByItemLink, ns.CALLER_ID, t.link)
    else
        price = safe(ns.orig and ns.orig.GetAuctionPriceByItemID, ns.CALLER_ID, t.id)
    end
    if type(price) == "number" and price > 0 then return price end
    return nil
end

function R.AuctionatorAge(item)
    local t = target(item)
    local age
    if t.variant and t.link then
        age = safe(ns.orig and ns.orig.GetAuctionAgeByItemLink, ns.CALLER_ID, t.link)
    else
        age = safe(ns.orig and ns.orig.GetAuctionAgeByItemID, ns.CALLER_ID, t.id)
    end
    if type(age) == "number" and age >= 0 then return floor(age) end
    return nil
end

---------------------------------------------------------------------------
-- Decision
---------------------------------------------------------------------------

-- what: "price" (default), "age" or "exact". An age or exactness lookup only needs the source, so the price guards
-- are skipped for it, and an exactness lookup stops as soon as Midas has a price (any source having one answers it).
-- Returns source, price, age, reason.
--   source: "midas" | "auctionator" | nil (neither has a price)
--   age: whole days (only computed when needAge or the policy needs it)
--   reason: "midas" | "guard" (Midas, price lifted to fair) | "highguard" (Midas, price lowered to fair) | "anysuffix" (variant answered with the any-suffix price) | "nomidas" (Midas has no price) |
--           "midasdown" (Midas not loaded or not ready) | "stale" | "fresher" | "none" (nobody has a price)
function R.Decide(item, metric, needAge, what)
    local db = ns.db
    local api = R.Midas()
    local t = target(item)

    if not api then
        local ap = R.AuctionatorPrice(t)
        if ap then return "auctionator", ap, R.AuctionatorAge(t), "midasdown" end
        return nil, nil, nil, "midasdown"
    end

    local key = t.key -- what Midas is asked; for a suffix variant it may become the base item (below)
    local D = ns.DEFAULTS
    local vfb = db and db.variantFallback
    if vfb == nil then vfb = D.variantFallback end
    vfb = vfb and t.variant and t.id ~= nil

    local mprice = R.MidasPrice(api, key, metric)
    local mreason = "midas"

    -- A variant's own price is right while it is fresh, but a variant that is rarely listed keeps its last seen
    -- price for ever. When that is older than the limit and Midas has seen the item more recently under any suffix,
    -- the any-suffix (cheapest of all variants) price is used: a floor, not a guess.
    if mprice and vfb then
        local limit = (db and db.variantStaleDays) or D.variantStaleDays
        local vage = R.MidasAge(api, key)
        if vage ~= nil and vage > limit then
            local bprice = R.MidasPrice(api, t.id, metric)
            local bage = R.MidasAge(api, t.id)
            if bprice and bage ~= nil and bage < vage then key, mprice, mreason = t.id, bprice, "anysuffix" end
        end
    end

    if not mprice then
        local ap = R.AuctionatorPrice(t)
        if ap then return "auctionator", ap, R.AuctionatorAge(t), "nomidas" end
        -- neither has this variant: the any-suffix price is still better than nothing
        if vfb then
            local bprice = R.MidasPrice(api, t.id, metric)
            if bprice then key, mprice, mreason = t.id, bprice, "anysuffix" end
        end
        if not mprice then return nil, nil, nil, "none" end
    end

    if what == "exact" then return "midas", mprice, nil, mreason end

    -- sanity guard: a lone mispriced listing (1c, a typo) drags "current" far under what the item really sells
    -- for; when it is more than guardBelow percent under Midas' fair price, the fair price is used instead
    local guardOn = db and db.guard
    if guardOn == nil then guardOn = D.guard end
    if guardOn and metric ~= "fair" and what ~= "age" then
        local fair = R.MidasPrice(api, key, "fair")
        local below = (db and db.guardBelow) or D.guardBelow
        if fair and mprice * 100 < fair * (100 - below) then
            mprice, mreason = fair, "guard"
        end
    end

    -- upper guard (off unless chosen): a thin listing far above what the item really sells for is lowered to fair
    if db and db.highGuard and metric ~= "fair" and what ~= "age" then
        local fair = R.MidasPrice(api, key, "fair")
        local above = db.highGuardAbove or D.highGuardAbove
        if fair and mprice * 100 > fair * (100 + above) then
            mprice, mreason = fair, "highguard"
        end
    end

    local policy = db and db.policy or D.policy
    if policy == "midasFirst" then
        return "midas", mprice, needAge and R.MidasAge(api, key) or nil, mreason
    end

    -- A price lookup under unlessStale only needs to know whether Midas is stale. One cheap read answers "fresh" for
    -- almost every item; only then are Auctionator and the exact age asked (the answer is the same either way).
    if policy == "unlessStale" and not needAge and ns.HasRealAuctionator() then
        local coarse = R.MidasCoarseAge(api, key)
        if coarse ~= nil and coarse <= (db and db.staleDays or D.staleDays) then return "midas", mprice, nil, mreason end
    end

    -- Ages are only worked out when something reads them: with no Auctionator price Midas answers alone, and the
    -- age is wanted only by an age lookup (a bag addon pricing hundreds of items asks for prices, not ages).
    local aprice = R.AuctionatorPrice(t)
    if not aprice then return "midas", mprice, needAge and R.MidasAge(api, key) or nil, mreason end
    local mage = R.MidasAge(api, key)

    if policy == "freshest" then
        local aage = R.AuctionatorAge(t)
        if mage ~= nil and aage ~= nil and aage < mage then return "auctionator", aprice, aage, "fresher" end
        return "midas", mprice, mage, mreason
    end

    -- unlessStale: Midas, unless its data is older than the limit AND Auctionator's is known to be fresher
    -- (Auctionator's age is only asked once Midas is known to be past the limit)
    local limit = db and db.staleDays or D.staleDays
    if mage ~= nil and mage > limit then
        local aage = R.AuctionatorAge(t)
        if aage ~= nil and aage < mage then return "auctionator", aprice, aage, "stale" end
    end
    return "midas", mprice, mage, mreason
end

---------------------------------------------------------------------------
-- Item links
---------------------------------------------------------------------------
local EQUIPMENT = { [2] = true, [4] = true } -- Enum.ItemClass.Weapon, Enum.ItemClass.Armor

-- Auctionator's own database keys for a link (the function its API uses), or nil when it is unavailable or the item
-- info is not loaded yet (Auctionator would answer asynchronously); ResolveLink then falls back to the link's name.
local function dbKeys(link)
    local A = rawget(_G, "Auctionator")
    local fn = type(A) == "table" and type(A.Utilities) == "table" and A.Utilities.DBKeyFromLink or nil
    if type(fn) ~= "function" then return nil end
    local keys
    local ok = pcall(fn, link, function(k) keys = k end)
    if ok and type(keys) == "table" then return keys end
    return nil
end

-- Link -> lookup target, or nil when the request must stay with Auctionator (battle pets, unknown class, another
-- key scheme, a name that cannot be told from the base item's). Plain items give { id, key = id }. Gear with a random
-- suffix gives { id, key = "gr:<id>:<suffix>", link, variant = true }: the suffix is Auctionator's key when its helper
-- answers, else the suffix text from the link's name. Midas files each variant under that key (it accepts both),
-- so the variant is priced, never the base item.
function R.ResolveLink(link)
    if type(link) ~= "string" then return nil end
    if issecretvalue and issecretvalue(link) then return nil end
    local id = tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)"))
    if not id then return nil end

    local C = _G.C_Item
    if not (C and C.GetItemInfoInstant) then return nil end
    local ok, _, _, _, _, _, classID = pcall(C.GetItemInfoInstant, link)
    if not ok or type(classID) ~= "number" then return nil end

    if EQUIPMENT[classID] then
        local keys = dbKeys(link)
        local first = keys and keys[1]
        if type(first) == "string" then
            if first == tostring(id) then return { id = id, key = id, link = link } end
            if first:match("^gr:" .. id .. ":.+") then
                return { id = id, key = first, link = link, variant = true }
            end
            return nil -- any other gear key scheme: leave it to Auctionator
        end
        -- Auctionator's helper unavailable or not ready (no Auctionator at all, or its item info not loaded): the name
        -- test it uses on Forever itself. A suffixed item's name is its base name plus the suffix text, and Midas
        -- files the variant under that text (gr:<id>:<suffix text>). Language-bound: a text Midas does not know has
        -- no series there, and the any-suffix fallback (or Auctionator) answers instead.
        local base = safe(C.GetItemNameByID, id)
        if type(base) ~= "string" or base == "" then return nil end
        local prefix = base .. " "
        local function suffixOf(n)
            if type(n) ~= "string" or n:sub(1, #prefix) ~= prefix then return nil end
            local text = n:sub(#prefix + 1)
            if text == "" or #text > 60 then return nil end
            return text
        end
        local named = safe(C.GetItemNameByID, link)
        local suffix = suffixOf(link:match("|h%[(.-)%]|h")) or suffixOf(named)
        if suffix then
            return { id = id, key = "gr:" .. id .. ":" .. suffix, link = link, variant = true }
        end
        if named ~= base then return nil end -- a name we cannot tell from the base item's: leave it to Auctionator
    end
    return { id = id, key = id, link = link }
end
