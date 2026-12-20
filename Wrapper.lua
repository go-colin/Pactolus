-- Pactolus: Wrapper. Replaces price, age and exactness lookups on Auctionator.API.v1 with versions that
-- look at the callerID, and relays Midas updates to the DB-update callbacks of routed callers.
-- Everything else in Auctionator.API.v1 is left alone.
local addonName, ns = ...
local R = ns.Resolver
local Modules = ns.CallerModules

-- the functions as Auctionator defined them; Resolver reads Auctionator through these
ns.orig = {}
-- names wrapped / looked for but not found, for /pactolus status
ns.wrapped, ns.missing = {}, {}

local installed = false

local function v1()
    local A = rawget(_G, "Auctionator")
    local api = type(A) == "table" and A.API or nil
    local v = type(api) == "table" and api.v1 or nil
    if type(v) == "table" then return v end
    return nil
end

-- what a routed lookup answers once a source has been chosen
local EXTRACT = {
    price = function(_, price) return price end,
    -- Auctionator's contract: whole days, nil when older than 21 days
    age = function(_, _, age)
        if age and age > R.MAX_AGE then return nil end
        return age
    end,
    -- "exact" in Auctionator only means a price is stored for the item
    exact = function() return true end,
}
local NEEDS_AGE = { price = false, age = true, exact = false }

-- Callers answered while Midas was not ready hold prices that Midas' READY makes out of date; only they are told when
-- Midas becomes ready. (A caller answered once Midas was ready has nothing to refresh, and a "prices were updated"
-- callback at every login would read as a scan to addons that stamp the time of the last update.)
local MAX_MARKS = 64
local needsReady, needsCount, readyAll = {}, 0, false
-- Midas announces its server prices once, right after READY, at every login. Only callers answered before that can
-- hold a price from without them, so only they are told (see the same stamping concern above).
local early, earlyCount, earlyAll, serverSeen = {}, 0, false, false

local function markEarly(callerID)
    if serverSeen or early[callerID] then return end
    if earlyCount >= MAX_MARKS then
        earlyAll = true
        return
    end
    early[callerID], earlyCount = true, earlyCount + 1
end

local function markNeedsReady(callerID)
    if needsReady[callerID] then return end
    if needsCount >= MAX_MARKS then
        readyAll = true -- too many to track: the safe side is to tell every routed caller
        return
    end
    needsReady[callerID], needsCount = true, needsCount + 1
end

local function clearMarks()
    needsReady, needsCount, readyAll = {}, 0, false
end

local function wrapLookup(v, name, what, byLink)
    local orig = v[name]
    if type(orig) ~= "function" then
        ns.missing[#ns.missing + 1] = name
        return
    end
    ns.orig[name] = orig
    local extract, needAge, counts = EXTRACT[what], NEEDS_AGE[what], (what == "price")

    v[name] = function(callerID, item, ...)
        if (byLink and type(item) == "string") or (not byLink and type(item) == "number") then
            local metric, stats = ns.Route(callerID)
            if metric then
                local id = item
                if byLink then id = R.ResolveLink(item) end
                if id then
                    if counts and stats then stats.asked = stats.asked + 1 end
                    local source, price, age, reason = R.Decide(id, metric, needAge, what)
                    if reason == "midasdown" then markNeedsReady(callerID) end
                    markEarly(callerID)
                    if counts and (reason == "nomidas" or reason == "none") then
                        ns.RecordMiss(id, source ~= nil)
                    end
                    if counts and reason then ns.reasonCounts[reason] = (ns.reasonCounts[reason] or 0) + 1 end
                    if counts and reason == "guard" then ns.guardHits = ns.guardHits + 1 end
                    if counts and reason == "anysuffix" then ns.variantHits = ns.variantHits + 1 end
                    if source then
                        if counts and stats then
                            if source == "midas" then stats.midas = stats.midas + 1 else stats.fallback = stats.fallback + 1 end
                        end
                        if counts then price = Modules.AdjustPrice(callerID, price) end
                        return extract(source, price, age)
                    end
                elseif counts and stats then
                    stats.asked = stats.asked + 1
                    stats.pass = stats.pass + 1
                end
            elseif counts and stats then
                stats.asked = stats.asked + 1
                stats.pass = stats.pass + 1
            end
        end
        -- not routed, nothing known, or bad arguments (Auctionator raises its own usage error)
        if counts and Modules.HasPriceRule(callerID) then
            local price = orig(callerID, item, ...)
            return Modules.AdjustPrice(callerID, price)
        end
        return orig(callerID, item, ...)
    end
    ns.wrapped[#ns.wrapped + 1] = name
end

---------------------------------------------------------------------------
-- DB-update callbacks
---------------------------------------------------------------------------
local listeners = {}    -- { id = callerID, fn = callback }
local MAX_LISTENERS = 256
local MAX_PER_CALLER = 8 -- a caller that registers a fresh function every time must not crowd the others out
local pending = false
local pendingAll, pendingReady, pendingServer = false, false, false
local pendingCallers = {} -- callers whose own settings changed: told whatever their source is

ns.listenerCount = function() return #listeners end

local function flush()
    pending = false
    local all, ready, server = pendingAll, pendingReady, pendingServer
    pendingAll, pendingReady, pendingServer = false, false, false
    local changed = pendingCallers
    pendingCallers = {}
    if not ns.db or not ns.db.enabled then return end
    local midas = R.Midas()
    -- everyone when prices really changed; after READY alone only the callers that were answered without Midas
    local everyone = all or (ready and readyAll) or (server and earlyAll)
    local marks, asked = needsReady, early
    if midas and (all or ready or server) then clearMarks() end
    if server then early, earlyCount, earlyAll = {}, 0, false end
    -- snapshot: a callback may register another listener
    local snapshot = {}
    for i = 1, #listeners do snapshot[i] = listeners[i] end
    for i = 1, #snapshot do
        local l = snapshot[i]
        if changed[l.id] or (midas and ns.IsRouted(l.id)
            and (everyone or (ready and marks[l.id]) or (server and (asked[l.id] or marks[l.id])))) then
            local ok, err = pcall(l.fn)
            if not ok then
                local handler = geterrorhandler and geterrorhandler()
                if handler then handler(err) end
            end
        end
    end
end

-- Tell routed callers that prices may have changed. Several requests within half a second give one run.
-- kind "READY": Midas just became ready (see markNeedsReady); "SERVER": its server prices came in (see markEarly);
-- "CALLER": one caller's own settings changed, tell it alone; anything else: data or settings changed, tell everyone
-- routed.
function ns.NotifyListeners(kind, callerID)
    if kind == "CALLER" then pendingCallers[callerID] = true
    elseif kind == "READY" then pendingReady = true
    elseif kind == "SERVER" then pendingServer = true
    else pendingAll = true end
    if pending then return end
    pending = true
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(0.5, flush)
    else
        flush()
    end
end

local function wrapRegister(v)
    local orig = v.RegisterForDBUpdate
    if type(orig) ~= "function" then
        ns.missing[#ns.missing + 1] = "RegisterForDBUpdate"
        return
    end
    ns.orig.RegisterForDBUpdate = orig
    v.RegisterForDBUpdate = function(callerID, callback, ...)
        -- Auctionator validates the arguments first and keeps its own subscription
        local result = orig(callerID, callback, ...)
        if type(callerID) == "string" and callerID ~= "" and callerID ~= ns.CALLER_ID
            and type(callback) == "function"
            and not (issecretvalue and issecretvalue(callerID)) then
            -- one entry per caller and function; past MAX_PER_CALLER the caller's oldest entry makes room
            local count, oldest = 0, nil
            for i = 1, #listeners do
                local l = listeners[i]
                if l.id == callerID then
                    if l.fn == callback then return result end
                    count = count + 1
                    oldest = oldest or i
                end
            end
            if count >= MAX_PER_CALLER then
                table.remove(listeners, oldest)
            elseif #listeners >= MAX_LISTENERS then
                return result
            end
            listeners[#listeners + 1] = { id = callerID, fn = callback }
        end
        return result
    end
    ns.wrapped[#ns.wrapped + 1] = "RegisterForDBUpdate"
end

---------------------------------------------------------------------------
-- Installation
---------------------------------------------------------------------------
function ns.InstallWrappers()
    if installed then return true end
    local v = v1()
    if not v then return false end
    ns.wrapped, ns.missing = {}, {}
    wrapLookup(v, "GetAuctionPriceByItemID", "price", false)
    wrapLookup(v, "GetAuctionPriceByItemLink", "price", true)
    wrapLookup(v, "GetAuctionAgeByItemID", "age", false)
    wrapLookup(v, "GetAuctionAgeByItemLink", "age", true)
    wrapLookup(v, "IsAuctionDataExactByItemID", "exact", false)
    wrapLookup(v, "IsAuctionDataExactByItemLink", "exact", true)
    wrapRegister(v)
    installed = true
    return true
end

function ns.IsInstalled() return installed end

-- Auctionator's table was replaced (the real one loaded after our stand-in): wrap the new functions
function ns.Reinstall()
    installed = false
    ns.orig = {}
    return ns.InstallWrappers()
end

local midasHooked = false
local function onMidasEvent(event, payload)
    if event == "SCAN_STOPPED" then
        -- A stored full or price scan has already sent SCAN_COMPLETE, so their stop alone means aborted or failed:
        -- announcing it would make callers stamp a scan that never happened. A Quick Scan has no other event.
        local kind = type(payload) == "table" and payload.kind
        if kind ~= "full" and kind ~= "price" then ns.NotifyListeners() end
    elseif event == "READY" then
        ns.NotifyListeners("READY")
    elseif event == "SERVER_PRICES_LOADED" then
        serverSeen = true
        ns.NotifyListeners("SERVER")
    else
        ns.NotifyListeners()
    end
end

function ns.HookMidas()
    if midasHooked then return true end
    local api = rawget(_G, "MidasAPI")
    if type(api) ~= "table" or type(api.RegisterCallback) ~= "function" then return false end
    -- SCAN_STOPPED is for Midas' Quick Scan, which stores prices without a SCAN_COMPLETE (see onMidasEvent).
    -- AH_CLOSED: searches and Live Snipe move live prices during a visit without any event, so callers ask once at its end.
    for _, event in ipairs({ "READY", "SCAN_COMPLETE", "SCAN_STOPPED", "IMPORT_COMPLETE", "SERVER_PRICES_LOADED", "AH_CLOSED" }) do
        pcall(api.RegisterCallback, event, onMidasEvent)
    end
    midasHooked = true
    return true
end

function ns.IsMidasHooked() return midasHooked end

-- Auctionator and Midas load before Pactolus (OptionalDeps); the later events are for odd load orders
ns.InstallWrappers()
ns.HookMidas()

ns.On("ADDON_LOADED", function(name)
    if name == "Auctionator" then ns.InstallWrappers() end
    if name == "Midas" then ns.HookMidas() end
end)
ns.On("PLAYER_LOGIN", function()
    ns.InstallWrappers()
    ns.HookMidas()
end)
