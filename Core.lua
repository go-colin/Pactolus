-- Pactolus: answers other addons' Auctionator price requests with Midas prices.
-- Core: namespace, saved variables, caller registry, routing decision, event dispatch.
local addonName, ns = ...
local L = ns.L

ns.name = addonName
ns.version = "0.1.7"

-- callerID Pactolus uses for its own calls into Auctionator; never routed.
ns.CALLER_ID = "Pactolus"
-- callers recorded automatically (the user can still set others by hand)
ns.MAX_CALLERS = 64
ns.MAX_ID_LENGTH = 48
ns.MODES = { midas = true, auctionator = true }
ns.METRICS = { current = true, fair = true, live = true, quick = true, depth = true }
ns.POLICIES = { midasFirst = true, unlessStale = true, freshest = true }
ns.STALE_MIN, ns.STALE_MAX = 1, 30
-- Both guards count in percent away from Midas' fair price, the way Midas' tooltip says it ("35% below fair").
-- sanity guard: a price more than guardBelow percent under the fair price is replaced by the fair price
ns.GUARD_MIN, ns.GUARD_MAX = 5, 90
-- upper guard (opt-in): a price more than highGuardAbove percent over the fair price is replaced by the fair price
ns.HIGH_GUARD_MIN, ns.HIGH_GUARD_MAX = 10, 900
-- "Cheapest units average" price: how many of the cheapest units are averaged
ns.DEPTH_MIN, ns.DEPTH_MAX = 2, 100
ns.MAX_MISSES = 300

ns.DEFAULTS = {
    enabled = true,
    defaultMode = "midas",
    metric = "current",
    depthUnits = 5,
    policy = "unlessStale",
    staleDays = 3,
    guard = true,
    guardBelow = 75,
    highGuard = false,
    highGuardAbove = 200,
    variantFallback = true,
    variantStaleDays = 7,
    standalone = true,
    welcome = true,
}

-- this session only, never saved: [callerID] = { asked, midas, fallback, pass } (price requests)
ns.session = {}
ns.overflow = { asked = 0, midas = 0, fallback = 0, pass = 0 }
-- this session only: how often the sanity guard replaced a price
ns.guardHits = 0
-- how many price answers each decision reason gave this session (see Resolver.Decide), shown by /pactolus status
ns.REASONS = { "midas", "guard", "highguard", "anysuffix", "nomidas", "midasdown", "stale", "fresher", "none" }
ns.reasonCounts = {}
-- this session only: how often a suffix variant was answered with the any-suffix price
ns.variantHits = 0
-- this session only: items Midas had no price for. [key string] = { key, id, link, n, auctionator = bool }
ns.misses = {}
ns.missCount = 0

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers = {}

function ns.On(event, fn)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
        frame:RegisterEvent(event)
    end
    list[#list + 1] = fn
end

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then
            local handler = geterrorhandler and geterrorhandler()
            if handler then handler(err) end
        end
    end
end)

---------------------------------------------------------------------------
-- Output
---------------------------------------------------------------------------
function ns.Print(text)
    print("|cffE8B44A" .. L.ADDON_TITLE .. "|r " .. tostring(text))
end

function ns.Money(copper)
    if type(copper) ~= "number" then return L.NONE end
    copper = math.floor(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then return string.format("%dg %02ds %02dc", g, s, c) end
    if s > 0 then return string.format("%ds %02dc", s, c) end
    return string.format("%dc", c)
end

---------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------
-- a whole number within [min, max]; anything unusable gives the default
local function whole(value, min, max, default)
    value = tonumber(value)
    if not value or value ~= value then return default end
    value = math.floor(value)
    if value < min then return min end
    if value > max then return max end
    return value
end

local function sanitize(db)
    local D = ns.DEFAULTS
    if type(db.enabled) ~= "boolean" then db.enabled = D.enabled end
    if type(db.defaultMode) ~= "string" or not ns.MODES[db.defaultMode] then db.defaultMode = D.defaultMode end
    if type(db.metric) ~= "string" or not ns.METRICS[db.metric] then db.metric = D.metric end
    if type(db.policy) ~= "string" or not ns.POLICIES[db.policy] then db.policy = D.policy end
    local days = tonumber(db.staleDays)
    if not days or days ~= days then
        days = D.staleDays
    end
    days = math.floor(days)
    if days < ns.STALE_MIN then days = ns.STALE_MIN end
    if days > ns.STALE_MAX then days = ns.STALE_MAX end
    db.staleDays = days

    db.depthUnits = whole(db.depthUnits, ns.DEPTH_MIN, ns.DEPTH_MAX, D.depthUnits)
    if type(db.guard) ~= "boolean" then db.guard = D.guard end
    if type(db.welcome) ~= "boolean" then db.welcome = D.welcome end
    if type(db.standalone) ~= "boolean" then db.standalone = D.standalone end
    -- up to 0.1.6 alpha 4 both were saved as a percent OF fair; convert once, so the guards act as before
    if db.guardBelow == nil and tonumber(db.guardPercent) then db.guardBelow = 100 - tonumber(db.guardPercent) end
    if db.highGuardAbove == nil and tonumber(db.highGuardPercent) then
        db.highGuardAbove = tonumber(db.highGuardPercent) - 100
    end
    db.guardPercent, db.highGuardPercent = nil, nil
    db.guardBelow = whole(db.guardBelow, ns.GUARD_MIN, ns.GUARD_MAX, D.guardBelow)

    if type(db.highGuard) ~= "boolean" then db.highGuard = D.highGuard end
    db.highGuardAbove = whole(db.highGuardAbove, ns.HIGH_GUARD_MIN, ns.HIGH_GUARD_MAX, D.highGuardAbove)

    if type(db.variantFallback) ~= "boolean" then db.variantFallback = D.variantFallback end
    local vdays = tonumber(db.variantStaleDays)
    if not vdays or vdays ~= vdays then vdays = D.variantStaleDays end
    vdays = math.floor(vdays)
    if vdays < ns.STALE_MIN then vdays = ns.STALE_MIN end
    if vdays > ns.STALE_MAX then vdays = ns.STALE_MAX end
    db.variantStaleDays = vdays

    if type(db.callers) ~= "table" then db.callers = {} end
    for id, entry in pairs(db.callers) do
        if type(id) ~= "string" or type(entry) ~= "table" then
            db.callers[id] = nil
        else
            if entry.mode ~= nil and (type(entry.mode) ~= "string" or not ns.MODES[entry.mode]) then entry.mode = nil end
            if entry.metric ~= nil and (type(entry.metric) ~= "string" or not ns.METRICS[entry.metric]) then entry.metric = nil end
            if entry.seen ~= nil and type(entry.seen) ~= "number" then entry.seen = nil end
            if entry.addon ~= nil and type(entry.addon) ~= "string" then entry.addon = nil end
        end
    end
    -- schema 2 added db.modules (CallerModule settings); callers[] is unchanged, so an older Pactolus still reads it
    ns.CallerModules.InitSettings(db)
    ns.Overlay.InitSettings(db)
    db.schema = 2
end

function ns.InitDB()
    if type(_G.PactolusDB) ~= "table" then _G.PactolusDB = {} end
    sanitize(_G.PactolusDB)
    ns.db = _G.PactolusDB
end

ns.On("ADDON_LOADED", function(name)
    if name == addonName then ns.InitDB() end
end)

---------------------------------------------------------------------------
-- Misses: items a routed request asked for that Midas has no price for (session only, capped)
---------------------------------------------------------------------------
-- item: an item ID or a lookup target from Resolver.ResolveLink; hasAuctionator: Auctionator answered instead
function ns.RecordMiss(item, hasAuctionator)
    local key, id, link
    if type(item) == "table" then key, id, link = item.key, item.id, item.link else key, id = item, item end
    if key == nil then return end
    if ns.Resolver and ns.Resolver.NeverListed(id) then return end -- never listed: not a gap in Midas' data
    local name = tostring(key)
    local entry = ns.misses[name]
    if not entry then
        if ns.missCount >= ns.MAX_MISSES then return end
        entry = { key = key, id = id, link = link, n = 0 }
        ns.misses[name] = entry
        ns.missCount = ns.missCount + 1
    end
    entry.n = entry.n + 1
    entry.auctionator = hasAuctionator and true or false
end

-- most asked-for first
function ns.MissList()
    local list = {}
    -- a bind-on-equip item the player has put on, or owns as a bound copy, cannot be sold: it is not a gap either
    local bound = next(ns.misses) and ns.Resolver and ns.Resolver.OwnedBoundIDs() or {}
    for name, entry in pairs(ns.misses) do
        -- an item recorded before the client knew its bind type may turn out never to be listed: drop it now
        if (ns.Resolver and ns.Resolver.NeverListed(entry.id)) or (type(entry.id) == "number" and bound[entry.id]) then
            ns.misses[name] = nil
            ns.missCount = ns.missCount - 1
        else
            list[#list + 1] = entry
        end
    end
    table.sort(list, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return tostring(a.key) < tostring(b.key)
    end)
    return list
end

function ns.ClearMisses()
    ns.misses, ns.missCount = {}, 0
end

---------------------------------------------------------------------------
-- Callers
---------------------------------------------------------------------------
local function callerCount()
    local n = 0
    for _ in pairs(ns.db.callers) do n = n + 1 end
    return n
end

-- The addon folder the current call comes from, read off the call stack: the first one that is not Pactolus. The
-- callerID is whatever name the addon chose to send, so this is what ties it to something in the addon list.
local function callingAddon()
    if type(debugstack) ~= "function" then return nil end
    local ok, stack = pcall(debugstack, 1, 12, 0)
    if not ok or type(stack) ~= "string" then return nil end
    -- "Ons" rather than "AddOns": long paths are cut at the front
    for folder in stack:gmatch("Ons[/\\]([^/\\\n]+)[/\\]") do
        if folder ~= addonName then return folder end
    end
    return nil
end

local looked = {} -- [callerID] = true: the stack is read once per caller and session, never per price

-- the saved entry of a caller, created on first sight (up to MAX_CALLERS); nil when full or unusable
function ns.TouchCaller(id)
    local db = ns.db
    if not db then return nil end
    local entry = db.callers[id]
    local new = not (entry and entry.seen)
    if not entry then
        if #id > ns.MAX_ID_LENGTH or callerCount() >= ns.MAX_CALLERS then return nil end
        entry = {}
        db.callers[id] = entry
    end
    if not looked[id] then
        looked[id] = true
        entry.addon = callingAddon() or entry.addon
    end
    if new then
        entry.seen = time()
        ns.CallersChanged()
    end
    return entry
end

-- user-driven change of one caller's override (field "mode" or "metric"; value nil = default)
function ns.SetCaller(id, field, value)
    local db = ns.db
    if not db or type(id) ~= "string" or (field ~= "mode" and field ~= "metric") then return end
    if value ~= nil then
        local set = (field == "mode") and ns.MODES or ns.METRICS
        if not set[value] then return end
    end
    local entry = db.callers[id]
    if not entry then
        entry = {}
        db.callers[id] = entry
    end
    entry[field] = value
    ns.NotifyListeners()
    ns.NotifyListeners("CALLER", id) -- the caller itself, also when it has just been switched to pass-through
end

function ns.ResetCallers()
    if not ns.db then return end
    for _, entry in pairs(ns.db.callers) do
        entry.mode, entry.metric = nil, nil
    end
    ns.CallerModules.Reset()
    ns.NotifyListeners()
end

function ns.Stats(id)
    local s = ns.session[id]
    if s then return s end
    if not ns.db or not ns.db.callers[id] then return ns.overflow end
    s = { asked = 0, midas = 0, fallback = 0, pass = 0 }
    ns.session[id] = s
    return s
end

-- true when a real Auctionator is loaded (not our own stand-in, see Standalone.lua)
function ns.HasRealAuctionator()
    local A = rawget(_G, "Auctionator")
    return A ~= nil and not (type(A) == "table" and A.PactolusStandalone)
end

-- effective settings of a caller, without side effects: mode, metric, hasOverride
-- Without a real Auctionator there is nothing to pass requests to, so the source is Midas whatever was saved;
-- the saved choice is kept for when Auctionator is back.
function ns.CallerSettings(id)
    local db = ns.db
    if not db then return ns.DEFAULTS.defaultMode, ns.DEFAULTS.metric, false end
    local entry = db.callers[id]
    local mode = (entry and entry.mode) or db.defaultMode
    if not ns.HasRealAuctionator() then mode = "midas" end
    local metric = (entry and entry.metric) or db.metric
    return mode, metric, entry ~= nil and (entry.mode ~= nil or entry.metric ~= nil)
end

-- The routing decision for one request.
-- Returns metric, stats. metric is nil when the request must go to Auctionator unchanged;
-- stats (may be nil for unusable callerIDs) is the session counter table of that caller.
function ns.Route(callerID)
    local db = ns.db
    if not db then return nil, nil end
    if type(callerID) ~= "string" or callerID == "" or callerID == ns.CALLER_ID then return nil, nil end
    if issecretvalue and issecretvalue(callerID) then return nil, nil end
    ns.TouchCaller(callerID)
    local stats = ns.Stats(callerID)
    if not db.enabled then return nil, stats end
    local mode, metric = ns.CallerSettings(callerID)
    if mode ~= "midas" then return nil, stats end
    return metric, stats
end

-- Whether a caller's requests are routed to Midas right now, without recording the caller.
-- Used for update callbacks: addons that only listen (Auctionator's own reagent search, for one)
-- are relayed Midas updates but do not appear on the Callers page.
function ns.IsRouted(callerID)
    local db = ns.db
    if not db or not db.enabled then return false end
    if type(callerID) ~= "string" or callerID == "" or callerID == ns.CALLER_ID then return false end
    local mode = ns.CallerSettings(callerID)
    return mode == "midas"
end

-- how a caller is shown: Auctionator asks its own API for disenchant materials and for the crafting window's costs
-- (under a name in the client's language)
function ns.CallerLabel(id)
    if id == "Auctionator" then return string.format(L.CALLER_DISENCHANT, id) end
    local reagents = rawget(_G, "AUCTIONATOR_L_REAGENT_SEARCH") or "Reagent Search"
    if id == reagents then return string.format(L.CALLER_CRAFTING, id) end
    local module = ns.CallerModules.byID[id]
    if module and module.nativeMidas then return string.format(L.CALLER_NATIVE_MIDAS, id) end
    local addon = ns.db and ns.db.callers[id] and ns.db.callers[id].addon
    if addon and addon:lower() ~= id:lower() then return string.format(L.CALLER_FROM_ADDON, id, addon) end
    return id
end

-- sorted list for the options page: { id, seen (epoch or nil), known (bool) }
function ns.CallerList()
    local out, have = {}, {}
    for _, module in ipairs(ns.CallerModules.list) do
        -- listed before its first request only when installed and without Midas support of its own
        if not module.nativeMidas and ns.CallerModules.IsPresent(module) then
            local id = module.id
            have[id] = true
            local entry = ns.db and ns.db.callers[id]
            out[#out + 1] = { id = id, seen = entry and entry.seen or nil, known = true }
        end
    end
    if ns.db then
        for id, entry in pairs(ns.db.callers) do
            if not have[id] then
                out[#out + 1] = { id = id, seen = entry.seen, known = false }
            end
        end
    end
    table.sort(out, function(a, b) return a.id:lower() < b.id:lower() end)
    return out
end

-- filled in by Options.lua: a caller was seen for the first time
function ns.CallersChanged() end

-- filled in by Wrapper.lua; here so options code can call it before the wrapper exists
function ns.NotifyListeners() end
