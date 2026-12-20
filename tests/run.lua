-- Offline tests for Pactolus (Lua 5.1, stubbed WoW API, Auctionator and Midas).
-- Run: python3 tests/run_tests.py   (needs: pip install lupa)
-- These are unit checks of the routing logic. They are NOT in-game results.

local realPrint = print
local FILES = { "Locale.lua", "Core.lua", "UI/Overlay.lua", "CallerModule/Registry.lua", "CallerModule/Default.lua",
    "CallerModule/ForeverFishing.lua", "Resolver.lua", "Standalone.lua", "Wrapper.lua", "Options.lua", "Commands.lua" }
local GLOBALS = { "debugstack", "C_AddOns", "AUCTIONATOR_L_REAGENT_SEARCH", "Auctionator", "MidasAPI", "C_Item", "C_Container", "ItemLocation", "NUM_BAG_SLOTS", "C_Timer", "Settings", "PactolusDB", "SlashCmdList",
    "SLASH_PACTOLUS1", "issecretvalue", "InCombatLockdown", "GameTooltip", "MinimalSliderWithSteppersMixin",
    "CreateFrame", "hooksecurefunc", "ForeverFishing", "ForeverFishingBar", "geterrorhandler", "GetLocale", "time", "UIParent" }

---------------------------------------------------------------------------
-- tiny test framework
---------------------------------------------------------------------------
local failures, passed = {}, 0
local function check(cond, msg)
    if not cond then error(msg or "check failed", 2) end
end
local function eq(a, b, msg)
    if a ~= b then error((msg or "values differ") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        realPrint("  ok   " .. name)
    else
        failures[#failures + 1] = name .. ": " .. tostring(err)
        realPrint("  FAIL " .. name .. "\n       " .. tostring(err))
    end
end

---------------------------------------------------------------------------
-- stubs
---------------------------------------------------------------------------
local W -- the current world

local function newFrame(kind, template)
    local f = { kind = kind, template = template, scripts = {}, events = {}, shown = true }
    return setmetatable(f, { __index = function(_, key)
        -- any unknown method is a no-op returning the frame (chaining) except the ones below
        return function(self) return self end
    end })
end
local frameMethods
function frameMethods(f)
    function f.RegisterEvent(self, e) self.events[e] = true end
    function f.SetScript(self, name, fn) self.scripts[name] = fn end
    function f.CreateFontString(self)
        local fs = frameMethods(newFrame("FontString"))
        if not rawget(self, "strings") then self.strings = {} end
        self.strings[#self.strings + 1] = fs
        return fs
    end
    function f.SetFrameStrata(self, strata) self.strata = strata end
    function f.SetFrameLevel(self, level) self.level = level end
    function f.Show(self) self.shown = true end
    function f.Hide(self) self.shown = false end
    function f.IsVisible(self) return self.shown end
    function f.Enable(self) self.enabled = true end
    function f.Disable(self) self.enabled = false end
    function f.SetText(self, t) self.text = t end
    return f
end

local function makeAuctionator(data)
    local A = { API = { v1 = {} } }
    -- Auctionator's helper: calls back at once only when the item info is "loaded" (data.dbKeys has the link)
    A.Utilities = { DBKeyFromLink = function(link, cb)
        local k = data.dbKeys and data.dbKeys[link]
        if k then cb(k) end
    end }
    local v = A.API.v1
    local function verify(c)
        if type(c) ~= "string" or c == "" then error("Invalid callerID. Use the name of your add-on.", 3) end
    end
    local function idOf(link) return tonumber(link:match("item:(%d+)")) end
    v.GetAuctionPriceByItemID = function(c, id)
        verify(c)
        if type(id) ~= "number" then error("Usage Auctionator.API.v1.GetAuctionPriceByItemID(string, number)", 2) end
        return data.prices[id]
    end
    v.GetAuctionPriceByItemLink = function(c, link)
        verify(c)
        if type(link) ~= "string" then error("Usage Auctionator.API.v1.GetAuctionPriceByItemLink(string, string)", 2) end
        if data.linkPrices and data.linkPrices[link] ~= nil then return data.linkPrices[link] end
        return data.prices[idOf(link) or -1]
    end
    v.GetAuctionAgeByItemID = function(c, id) verify(c) return data.ages[id] end
    v.GetAuctionAgeByItemLink = function(c, link)
        verify(c)
        if data.linkAges and data.linkAges[link] ~= nil then return data.linkAges[link] end
        return data.ages[idOf(link) or -1]
    end
    v.IsAuctionDataExactByItemID = function(c, id) verify(c) return data.prices[id] ~= nil end
    v.IsAuctionDataExactByItemLink = function(c, link) verify(c) return data.prices[idOf(link) or -1] ~= nil end
    v.GetDisenchantPriceByItemLink = function(c) verify(c) return 777 end
    v.RegisterForDBUpdate = function(c, cb)
        verify(c)
        if type(cb) ~= "function" then error("Usage Auctionator.API.v1.RegisterForDBUpdate(string, function)", 2) end
        data.dbListeners[#data.dbListeners + 1] = { c, cb }
    end
    return A
end

local function makeMidas(data)
    local api = {}
    local callbacks = {}
    api.IsReady = function() return data.ready end
    api.GetCurrentPrice = function(i) return data.current[i] end
    api.GetFairPrice = function(i) return data.fair[i] end
    api.GetQuickSellPrice = function(i) return data.quick[i] end
    api.GetLivePrice = function(i) return data.live[i] end
    api.GetMarketInfo = function(i)
        local seen = data.lastSeen[i]
        if seen then return { lastSeen = seen } end
        return nil
    end
    -- own scans with exact times, ascending ({ time = epoch }); `hours` keeps only the last N hours, as Midas does
    api.GetIntraday = function(i, hours)
        local list = data.intraday[i]
        if not list then return nil end
        local out = {}
        for _, e in ipairs(list) do
            if not hours or e.time >= _G.time() - hours * 3600 then out[#out + 1] = e end
        end
        if not out[1] then return nil end
        return out
    end
    api.GetLastScanTime = function() return data.lastScan end
    api.RegisterCallback = function(event, fn)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][fn] = true
        return true
    end
    data.fire = function(event, payload)
        for fn in pairs(callbacks[event] or {}) do fn(event, payload or {}) end
    end
    return api
end

-- opts: noAuctionator, noMidas, db (preset PactolusDB), settings (true = stub Settings API)
local function newWorld(opts)
    opts = opts or {}
    for _, k in ipairs(GLOBALS) do _G[k] = nil end
    W = { now = 1700000000, timers = {}, errors = {}, printed = {}, frames = {}, settingsLog = {}, globalWrites = {} }
    W.aData = { prices = {}, ages = {}, dbListeners = {} }
    W.mData = { ready = true, current = {}, fair = {}, quick = {}, live = {}, lastSeen = {}, intraday = {} }
    W.items = { classes = {}, names = {}, linkNames = {}, binds = {}, requested = {}, infoCalls = 0 }
    -- what the player owns: equipped[slot] and bags[bag][slot] = { id = itemID, bound = true/false }
    W.owned = { equipped = {}, bags = {}, bagSizes = {} }

    _G.SlashCmdList = {} -- Blizzard creates it before any addon loads
    _G.time = function() return W.now end
    _G.GetLocale = function() return "enUS" end
    _G.geterrorhandler = function() return function(e) W.errors[#W.errors + 1] = tostring(e) end end
    _G.C_Timer = { After = function(_, fn) W.timers[#W.timers + 1] = fn end }
    _G.hooksecurefunc = function(tbl, name, fn)
        local orig = tbl[name]
        tbl[name] = function(...) local r = orig(...); fn(...); return r end
    end
    if opts.ff then -- Forever Fishing builds its fishing bar once, in InitializeUI, at its own login
        local FF = {}
        function FF:InitializeUI()
            self.bar = newFrame("Frame")
            self.bar.GetFrameStrata = function() return "FULLSCREEN" end -- the real bar: HUD strata, level 160
            self.bar.GetFrameLevel = function() return 160 end
            _G.ForeverFishingBar = self.bar
        end
        _G.ForeverFishing = FF
        if opts.ff == "built" then FF:InitializeUI() end
    end
    _G.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        W.printed[#W.printed + 1] = table.concat(parts, " ")
    end
    _G.CreateFrame = function(kind, _, _, template)
        local f = frameMethods(newFrame(kind, template))
        W.frames[#W.frames + 1] = f
        return f
    end
    _G.UIParent = newFrame("Frame")
    _G.InCombatLockdown = function() return false end
    _G.C_Item = {
        GetItemInfoInstant = function(link)
            local id = type(link) == "number" and link or tonumber(tostring(link):match("item:(%d+)"))
            return id, "type", "subtype", "loc", "icon", W.items.classes[id]
        end,
        -- bind types exist only for items "cached" in W.items.binds; the rest return nothing, as an unloaded item does
        GetItemInfo = function(x)
            W.items.infoCalls = W.items.infoCalls + 1
            local bind = W.items.binds[x]
            if bind == nil then return nil end
            return "name", "link", 1, 1, 1, "type", "subtype", 1, "loc", "icon", 0, 0, 0, bind
        end,
        RequestLoadItemDataByID = function(id) W.items.requested[#W.items.requested + 1] = id end,
        DoesItemExist = function(loc) return W.ownedAt(loc) ~= nil end,
        GetItemID = function(loc)
            local it = W.ownedAt(loc)
            if not it then error("no item at that location", 2) end
            return it.id
        end,
        IsBound = function(loc)
            local it = W.ownedAt(loc)
            if not it then error("no item at that location", 2) end
            return it.bound
        end,
        GetItemNameByID = function(x)
            if type(x) == "number" then return W.items.names[x] end
            if W.items.linkNames[x] then return W.items.linkNames[x] end
            local id = tonumber(tostring(x):match("item:(%d+)"))
            return W.items.names[id]
        end,
    }
    function W.ownedAt(loc)
        if loc.equipSlot then return W.owned.equipped[loc.equipSlot] end
        local bag = W.owned.bags[loc.bagID]
        return bag and bag[loc.slotIndex]
    end
    _G.ItemLocation = {
        CreateFromEquipmentSlot = function(_, slot) return { equipSlot = slot } end,
        CreateFromBagAndSlot = function(_, bag, slot) return { bagID = bag, slotIndex = slot } end,
    }
    _G.C_Container = {
        GetContainerNumSlots = function(bag) return W.owned.bagSizes[bag] or 0 end,
    }
    if not opts.noAuctionator then _G.Auctionator = makeAuctionator(W.aData) end
    if not opts.noMidas then _G.MidasAPI = makeMidas(W.mData) end
    if opts.db then _G.PactolusDB = opts.db end

    if opts.settings then
        local S = { VarType = { Boolean = "boolean", String = "string", Number = "number" } }
        S.RegisterVerticalLayoutCategory = function(name)
            local c = { name = name, GetID = function() return 42 end }
            W.settingsLog.category = c
            return c
        end
        S.RegisterAddOnSetting = function(_, variable, key, tbl, valueType, name, default)
            local s = { variable = variable, key = key, tbl = tbl, valueType = valueType, name = name, default = default }
            function s.SetValueChangedCallback(self, fn) self.cb = fn end
            W.settingsLog.settings = W.settingsLog.settings or {}
            W.settingsLog.settings[#W.settingsLog.settings + 1] = s
            return s
        end
        S.CreateCheckbox = function() W.settingsLog.checkboxes = (W.settingsLog.checkboxes or 0) + 1 end
        S.CreateControlTextContainer = function()
            local c = { data = {} }
            function c.Add(self, value, label) self.data[#self.data + 1] = { value = value, label = label } end
            function c.GetData(self) return self.data end
            return c
        end
        S.CreateDropdown = function(_, _, optionsFunc)
            local data = optionsFunc()
            W.settingsLog.dropdowns = W.settingsLog.dropdowns or {}
            W.settingsLog.dropdowns[#W.settingsLog.dropdowns + 1] = data
        end
        S.CreateSliderOptions = function(lo, hi, step) return { lo = lo, hi = hi, step = step } end
        S.CreateSlider = function(_, _, options)
            W.settingsLog.sliders = W.settingsLog.sliders or {}
            W.settingsLog.sliders[#W.settingsLog.sliders + 1] = options
            W.settingsLog.slider = W.settingsLog.slider or options -- the first one: stale days
        end
        S.RegisterCanvasLayoutSubcategory = function(_, frame, name)
            W.settingsLog.canvas = frame
            return { name = name, GetID = function() return 43 end }
        end
        S.RegisterVerticalLayoutSubcategory = function(parent, name)
            W.settingsLog.subcategories = W.settingsLog.subcategories or {}
            local c = { name = name, parent = parent, GetID = function() return 44 end }
            W.settingsLog.subcategories[#W.settingsLog.subcategories + 1] = c
            return c
        end
        S.RegisterAddOnCategory = function(c) W.settingsLog.registered = c end
        S.OpenToCategory = function(id) W.settingsLog.opened = id end
        _G.Settings = S
        _G.GameTooltip = newFrame("GameTooltip")
    end

    local ns = {}
    -- Every addon file runs in a proxy environment that records each global write (bare "X = 1" and "_G.X = 1" alike,
    -- including re-assigning an existing global), then applies it to the real globals.
    local real = _G
    local env = {}
    setmetatable(env, {
        __index = function(_, k)
            if k == "_G" then return env end
            -- rawget(_G, ...) must see the real globals through the proxy
            if k == "rawget" then return function(t, key) if t == env then return real[key] end return rawget(t, key) end end
            return real[k]
        end,
        __newindex = function(_, k, v)
            W.globalWrites[#W.globalWrites + 1] = tostring(k)
            rawset(real, k, v)
        end,
    })
    for _, file in ipairs(FILES) do
        local chunk, err = loadfile(file)
        if not chunk then error("syntax error in " .. file .. ": " .. tostring(err)) end
        setfenv(chunk, env)
        chunk("Pactolus", ns)
    end
    W.ns = ns
    return ns
end

local function fireEvent(event, ...)
    for _, f in ipairs(W.frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

local function boot(opts)
    local ns = newWorld(opts)
    fireEvent("ADDON_LOADED", "Pactolus")
    fireEvent("PLAYER_LOGIN")
    return ns
end

local function runTimers()
    local list = W.timers
    W.timers = {}
    for _, fn in ipairs(list) do fn() end
    return #list
end

local DAY = 86400
local function v1() return _G.Auctionator.API.v1 end

---------------------------------------------------------------------------
-- tests
---------------------------------------------------------------------------
realPrint("Pactolus offline tests")

test("TOC lists exactly the files that exist and are tested", function()
    local onDisk = {}
    for name in ADDON_LUA_FILES:gmatch("[^\n]+") do onDisk[#onDisk + 1] = name end
    local tested = {}
    for _, name in ipairs(FILES) do tested[#tested + 1] = name end
    table.sort(tested)
    eq(table.concat(onDisk, ","), table.concat(tested, ","), "every .lua in the addon is listed and tested")
    local f = assert(io.open("Pactolus.toc", "r"))
    local toc = f:read("*a")
    f:close()
    local listed = {}
    for line in toc:gmatch("[^\r\n]+") do
        if not line:match("^%s*#") and line:match("%.lua$") then listed[#listed + 1] = (line:gsub("%s+$", ""):gsub("\\", "/")) end
    end
    eq(#listed, #FILES, "file count")
    for i, name in ipairs(FILES) do eq(listed[i], name, "TOC order") end
    check(toc:match("## Interface: 16001"), "Interface 16001")
    check(toc:match("## SavedVariables: PactolusDB"), "SavedVariables")
    check(toc:match("## OptionalDeps: Auctionator, Midas"), "OptionalDeps")
end)

test("wraps the 6 lookups and RegisterForDBUpdate; leaves the rest alone", function()
    boot()
    local ns = W.ns
    eq(#ns.wrapped, 7, "wrapped count")
    eq(#ns.missing, 0, "missing count")
    eq(ns.standalone, false, "a real Auctionator is never replaced by the stand-in")
    eq(_G.Auctionator.PactolusStandalone, nil, "its table is untouched")
    check(ns.orig.GetAuctionPriceByItemID ~= v1().GetAuctionPriceByItemID, "price function replaced")
    -- disenchant is not wrapped: still the stub's own function
    eq(v1().GetDisenchantPriceByItemLink("Jettison", "link"), 777, "disenchant passes through")
end)

test("MasterCraft gets Midas current price; unknown callers follow the default", function()
    boot()
    W.aData.prices[100], W.aData.ages[100] = 5000, 2
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 3600
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    eq(v1().GetAuctionPriceByItemID("SomeNewAddon", 100), 4000, "default wraps unseen callers")
    check(W.ns.db.callers.SomeNewAddon, "caller recorded")
end)

test("pass-through: per-caller, master switch, Midas not ready, our own callerID", function()
    boot()
    W.aData.prices[100] = 5000
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    W.ns.SetCaller("Syndicator", "mode", "auctionator")
    eq(v1().GetAuctionPriceByItemID("Syndicator", 100), 5000, "per-caller pass-through")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "others still routed")
    W.ns.db.enabled = false
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "master switch off")
    W.ns.db.enabled = true
    W.mData.ready = false
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "Midas not ready")
    W.mData.ready = true
    eq(v1().GetAuctionPriceByItemID("Pactolus", 100), 5000, "own callerID never routed")
end)

test("Auctionator is the fallback when Midas has no price; nil when neither has one", function()
    boot()
    W.aData.prices[200], W.aData.ages[200] = 700, 1
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 200), 700)
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 200), 1)
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 201), nil)
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 201), false, "exact falls through to Auctionator")
end)

test("policy 'unlessStale' (default): stale Midas yields to a fresher Auctionator price", function()
    boot()
    eq(W.ns.db.policy, "unlessStale")
    eq(W.ns.db.staleDays, 3)
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 5 * DAY   -- Midas 5 days old
    W.aData.prices[100], W.aData.ages[100] = 5000, 1                      -- Auctionator 1 day old
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "stale -> Auctionator")
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1, "age follows the chosen source")
    W.aData.ages[100] = nil                                               -- Auctionator age unknown/old
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "Auctionator not known to be fresher -> Midas")
    W.aData.ages[100] = 1
    W.ns.db.staleDays = 7
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "not stale under a 7-day limit")
    W.ns.db.staleDays = 3
    W.mData.lastSeen[100] = W.now - 3 * DAY
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "exactly at the limit is not stale")
    W.mData.lastSeen[100] = W.now - 5 * DAY
    W.aData.ages[100] = 5
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "equally old Auctionator: Midas")
    W.aData.ages[100] = 9                                                 -- Auctionator older than Midas
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "older Auctionator never replaces Midas")
end)

test("policies 'midasFirst' and 'freshest'", function()
    boot()
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 5 * DAY
    W.aData.prices[100], W.aData.ages[100] = 5000, 1
    W.ns.db.policy = "midasFirst"
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "midasFirst ignores age")
    W.ns.db.policy = "freshest"
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "freshest picks the newer")
    W.aData.ages[100] = 5
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "tie goes to Midas")
end)

test("Midas' age is only worked out when the answer or the policy reads it", function()
    boot()
    local marketCalls, aucAgeCalls = 0, 0
    local m = _G.MidasAPI.GetMarketInfo
    _G.MidasAPI.GetMarketInfo = function(...) marketCalls = marketCalls + 1 return m(...) end
    local a = W.ns.orig.GetAuctionAgeByItemID
    W.ns.orig.GetAuctionAgeByItemID = function(...) aucAgeCalls = aucAgeCalls + 1 return a(...) end
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 1 * DAY

    -- nobody else has a price: a price lookup never needs the age; an age lookup does
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    eq(marketCalls, 1, "price lookup, no Auctionator price: one cheap read decides, no exact age")
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1, "an age lookup still answers")
    check(marketCalls > 0, "an age lookup reads Midas' age")

    -- Auctionator has a price: Midas' age decides, but Auctionator's age only matters when Midas is stale
    W.aData.prices[100], W.aData.ages[100] = 5000, 0
    marketCalls, aucAgeCalls = 0, 0
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "fresh Midas keeps the answer")
    check(marketCalls > 0, "the stale test reads Midas' age")
    eq(aucAgeCalls, 0, "fresh Midas: Auctionator's age is not asked")
    W.mData.lastSeen[100] = W.now - 5 * DAY
    aucAgeCalls = 0
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "stale Midas: fresher Auctionator wins")
    check(aucAgeCalls > 0, "stale Midas: Auctionator's age is asked")
    -- an unknown Midas age cannot be stale: nothing to compare
    W.mData.lastSeen[100] = nil
    aucAgeCalls = 0
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "unknown Midas age stays with Midas")
    eq(aucAgeCalls, 0, "no Midas age: Auctionator's age is not asked")
end)

test("Midas' age is not worked out at all when Auctionator is absent", function()
    boot({ noAuctionator = true })
    local marketCalls = 0
    local m = _G.MidasAPI.GetMarketInfo
    _G.MidasAPI.GetMarketInfo = function(...) marketCalls = marketCalls + 1 return m(...) end
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 1 * DAY
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "stand-in answers from Midas")
    eq(marketCalls, 0, "bulk price lookups cost no age reads")
end)

test("price metric: default current, per-caller fair and live", function()
    boot()
    W.mData.current[100], W.mData.fair[100] = 4000, 4500
    W.mData.live[100] = { low = 3900, time = W.now }
    W.mData.lastSeen[100] = W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "default current")
    W.ns.SetCaller("Mastercraft", "metric", "fair")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4500, "fair")
    W.ns.SetCaller("Mastercraft", "metric", "live")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 3900, "live")
    W.mData.live[100] = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "live falls back to current")
    -- Midas marks a reading that a later scan has overtaken: that one is not "the newest price"
    W.mData.live[100] = { low = 600, time = W.now - 86400, current = false }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "overtaken live reading is skipped")
    W.mData.live[100] = { low = 3900, time = W.now, current = true }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 3900, "current live reading is used")
    W.mData.current[101] = nil
    W.mData.live[101] = { low = 700, time = W.now, current = false }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 101), 700, "with nothing else, the reading still answers")
    W.ns.SetCaller("Mastercraft", "metric", nil)
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "back to default")
end)

test("age answers follow Auctionator's contract (whole days, nil above 21)", function()
    boot()
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 2 * DAY
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 2)
    W.mData.lastSeen[100] = W.now - 30 * DAY
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), nil, "older than 21 days -> nil")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "price still answered")
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 100), true, "Midas price counts as exact")
end)

test("misses: quest items are never listed, so they are not a gap in Midas' data", function()
    boot()
    W.items.classes[900] = 12                                  -- Enum.ItemClass.Questitem (Nimboya's Pike)
    W.items.classes[901] = 7                                   -- trade goods
    eq(v1().GetAuctionPriceByItemID("Syndicator", 900), nil, "answered as before: no price")
    eq(v1().GetAuctionPriceByItemID("Syndicator", 901), nil)
    eq(W.ns.missCount, 1, "the quest item never took a slot of the capped record (before the list is built)")
    local list = W.ns.MissList()
    eq(#list, 1, "only the trade good is a miss")
    eq(list[1].id, 901)
    W.aData.prices[900] = 55                                   -- if Auctionator ever does know one, it still answers
    eq(v1().GetAuctionPriceByItemID("Syndicator", 900), 55, "a quest item with a price is not hidden")
    eq(#W.ns.MissList(), 1, "and still not listed as a miss")
end)

test("misses: soulbound and key items are never listed; answers are unchanged", function()
    boot()
    W.items.classes[910], W.items.binds[910] = 0, 1            -- Hearthstone: bind on pickup
    W.items.classes[911], W.items.binds[911] = 4, 1            -- crafted bind-on-pickup gear
    W.items.classes[912], W.items.binds[912] = 15, 7           -- bound to the account
    W.items.classes[913] = 13                                  -- a key (no bind type needed)
    W.items.classes[914], W.items.binds[914] = 4, 2            -- bind on equip: can be listed
    W.items.classes[915], W.items.binds[915] = 0, 0            -- no binding
    W.items.classes[916], W.items.binds[916] = 0, 3            -- bind on use: can be listed
    for id = 910, 916 do eq(v1().GetAuctionPriceByItemID("Syndicator", id), nil) end
    local ids = {}
    for _, e in ipairs(W.ns.MissList()) do ids[#ids + 1] = e.id end
    table.sort(ids)
    eq(table.concat(ids, ","), "914,915,916", "only items that can be listed are gaps")
    W.aData.prices[910] = 70
    eq(v1().GetAuctionPriceByItemID("Syndicator", 910), 70, "a never-listed item with a price is still answered")
end)

test("misses: an item whose info loads later drops out of the list", function()
    boot()
    W.items.classes[920] = 0                                   -- class known at once, bind type not cached yet
    eq(v1().GetAuctionPriceByItemID("Syndicator", 920), nil)
    eq(#W.ns.MissList(), 1, "unknown bind type: kept as a miss")
    eq(#W.items.requested, 1, "and asked to load")
    eq(W.items.requested[1], 920)
    eq(v1().GetAuctionPriceByItemID("Syndicator", 920), nil)
    eq(#W.items.requested, 1, "asked once per item")
    W.items.binds[920] = 1                                     -- Hearthstone info arrives
    eq(#W.ns.MissList(), 0, "listing re-checks it")
    eq(W.ns.missCount, 0, "and the count follows")
    local calls = W.items.infoCalls
    v1().GetAuctionPriceByItemID("Syndicator", 920)
    W.ns.MissList()
    eq(W.items.infoCalls, calls, "the verdict is cached")
end)

test("misses: a bind-on-equip item the player has bound stays out of the list", function()
    boot()
    for id = 930, 934 do W.items.classes[id], W.items.binds[id] = 4, 2 end -- bind on equip: listable by ID
    W.owned.equipped[16] = { id = 930, bound = true }          -- equipped, so bound now
    W.owned.bagSizes[0], W.owned.bagSizes[2] = 4, 2
    W.owned.bags[0] = { [3] = { id = 931, bound = true } }     -- a bound copy in the backpack
    W.owned.bags[2] = { [1] = { id = 932, bound = false } }    -- an unbound copy: still sellable, so a real gap
    for id = 930, 934 do eq(v1().GetAuctionPriceByItemID("Syndicator", id), nil) end
    local ids = {}
    for _, e in ipairs(W.ns.MissList()) do ids[#ids + 1] = e.id end
    table.sort(ids)
    eq(table.concat(ids, ","), "932,933,934", "bound copies are not gaps; unbound and unowned items are")
    eq(W.ns.missCount, 3, "and the count follows")
    W.aData.prices[930] = 80
    eq(v1().GetAuctionPriceByItemID("Syndicator", 930), 80, "answers are unchanged")
end)

test("misses: the bound-item scan is skipped for lookups and survives missing item APIs", function()
    boot()
    W.items.classes[940], W.items.binds[940] = 4, 2
    W.owned.equipped[1] = { id = 940, bound = true }
    local scans = 0
    local isBound = _G.C_Item.IsBound
    _G.C_Item.IsBound = function(loc) scans = scans + 1 return isBound(loc) end
    for _ = 1, 50 do v1().GetAuctionPriceByItemID("Syndicator", 940) end
    eq(scans, 0, "lookups never scan bags or equipment")
    eq(#W.ns.MissList(), 0, "listing does")
    check(scans > 0, "the scan ran")
    -- a client without the bag or item-location APIs: the list still works and keeps the item
    W.ns.ClearMisses()
    _G.C_Container, _G.ItemLocation = nil, nil
    v1().GetAuctionPriceByItemID("Syndicator", 940)
    eq(#W.ns.MissList(), 1, "no API, no filtering, no error")
    eq(#W.errors, 0, "no Lua error")
end)

test("age counts from Midas' exact scan time: hours-old data is not a day old", function()
    boot()
    -- Midas' day-rounded "last seen" says yesterday (30 h ago by the midnight rule); the scan itself was 3 h ago
    W.aData.prices[100], W.aData.ages[100] = 5000, 1
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 30 * 3600
    W.mData.intraday[100] = { { time = W.now - 20 * 3600 }, { time = W.now - 3 * 3600 } }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "Midas price")
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 0, "3 hours old is 0 days")
    -- no scan point newer than the day-rounded time: the day count stands
    W.mData.intraday[100] = { { time = W.now - 40 * 3600 } }
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1, "no newer exact time")
    -- a point 26 h old: still 1 day
    W.mData.intraday[100] = { { time = W.now - 26 * 3600 } }
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1, "26 hours is 1 day")
    -- a newer live reading counts as seen
    W.mData.intraday[100] = nil
    W.mData.live[100] = { low = 4000, time = W.now - 3600 }
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 0, "live reading an hour old")
    W.mData.live[100] = nil
    -- a Midas without GetIntraday keeps the day count
    W.mData.intraday[100] = { { time = W.now - 3 * 3600 } }
    _G.MidasAPI.GetIntraday = nil
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1, "older Midas: day count")
    -- an item with no exact times at all (imports, gear variants) keeps the day count
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now - 30 * 3600
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 1)
end)

test("an exact age of 0 ties with Auctionator's 0 instead of losing to it under 'newest data wins'", function()
    boot()
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 30 * 3600   -- day-rounded: 1 day
    W.mData.intraday[100] = { { time = W.now - 2 * 3600 } }                  -- exact: 2 hours
    W.aData.prices[100], W.aData.ages[100] = 5000, 0                         -- Auctionator: scanned today
    W.ns.db.policy = "freshest"
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "tie goes to Midas")
    W.mData.intraday[100] = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "without the exact time Auctionator's 0 beats Midas' 1")
end)

test("links: plain items route by id; a suffixed link without Midas data goes to Auctionator; unknown class and pets pass through", function()
    boot()
    W.mData.current[300], W.mData.lastSeen[300] = 111, W.now          -- potion
    W.aData.prices[300] = 999
    W.mData.current[400], W.mData.lastSeen[400] = 222, W.now          -- plain armor
    W.aData.prices[400] = 888
    W.mData.current[500], W.mData.lastSeen[500] = 333, W.now          -- suffixed armor
    W.aData.prices[500] = 777
    W.mData.current[600], W.mData.lastSeen[600] = 444, W.now          -- class unknown
    W.aData.prices[600] = 666
    W.items.classes[300], W.items.classes[400], W.items.classes[500] = 0, 4, 4
    W.items.names[400], W.items.names[500] = "Plain Robe", "Robe"
    W.items.linkNames["|cffffffff|Hitem:500::::::::|h[Robe of Healing]|h|r"] = "Robe of Healing"
    local link = function(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[x]|h|r" end

    eq(v1().GetAuctionPriceByItemLink("Syndicator", link(300)), 111, "non-gear link")
    eq(v1().GetAuctionPriceByItemLink("Syndicator", link(400)), 222, "plain gear link")
    eq(v1().GetAuctionPriceByItemLink("Syndicator", "|cffffffff|Hitem:500::::::::|h[Robe of Healing]|h|r"), 777, "suffixed gear with no Midas variant: Auctionator's variant price")
    eq(v1().GetAuctionPriceByItemLink("Syndicator", link(600)), 666, "unknown class passes through")
    eq(v1().GetAuctionPriceByItemLink("Syndicator", "|cff0070dd|Hbattlepet:1234:1:3|h[Pet]|h|r"), nil, "battle pet passes through")
    local st = W.ns.session.Syndicator
    eq(st.midas, 2, "midas count")
    eq(st.fallback, 1, "the suffixed link went to Auctionator: Midas has no such variant")
    eq(st.pass, 2, "pass count: the unknown class and the battle pet")
    eq(st.asked, 5, "every price request is counted")
end)

local VARIANT = "|cff1eff00|Hitem:500::::::::|h[Robe of the Hierophant]|h|r"

local function variantWorld()
    boot()
    W.items.classes[500] = 4
    W.items.names[500] = "Robe"
    W.items.linkNames[VARIANT] = "Robe of the Hierophant"   -- the game names a link with its suffix
    W.aData.dbKeys = { [VARIANT] = { "gr:500:35", "500" } }
    W.aData.prices[500] = 111                       -- Auctionator base item (cheapest of any suffix)
    W.aData.linkPrices = { [VARIANT] = 777 }        -- Auctionator, this variant
    W.mData.current[500], W.mData.lastSeen[500] = 333, W.now   -- Midas base item
end

test("suffix variants: Midas is asked for the variant key, never the base item", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 555, "variant price from Midas")
    eq(v1().GetAuctionAgeByItemLink("Syndicator", VARIANT), 0, "variant age from Midas")
    W.aData.prices[500] = nil                                       -- Auctionator would now answer false
    eq(v1().IsAuctionDataExactByItemLink("Syndicator", VARIANT), true, "exactness by link is routed")
    W.aData.prices[500] = 111
    eq(v1().GetAuctionPriceByItemID("Syndicator", 500), 333, "by item ID stays the base item")
    local st = W.ns.session.Syndicator
    eq(st.midas, 2, "both price calls answered by Midas")
    eq(st.pass, 0, "nothing passed through")
end)

test("suffix variants: no Midas data for the variant falls back to Auctionator's variant price", function()
    variantWorld()
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 777, "Auctionator by link, not Midas base 333")
    eq(W.ns.session.Syndicator.fallback, 1, "counted as fallback")
end)

test("suffix variants: stale Midas variant data yields to a fresher Auctionator variant", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now - 5 * DAY
    W.aData.linkAges = { [VARIANT] = 1 }
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 777, "unless-stale policy applies per variant")
    eq(v1().GetAuctionAgeByItemLink("Syndicator", VARIANT), 1)
end)

test("suffix variants: key helper not ready uses the link's name; other key schemes pass through", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now
    W.mData.current["gr:500:of the Hierophant"], W.mData.lastSeen["gr:500:of the Hierophant"] = 444, W.now
    W.aData.dbKeys[VARIANT] = nil                                   -- helper would answer asynchronously
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 444, "async: the suffix text from the link's name")
    W.aData.dbKeys[VARIANT] = { "g:500:60", "500" }                 -- item-level scheme (not Forever)
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 777, "other scheme: pass-through")
    eq(W.ns.session.Syndicator.midas, 1, "only the first answer came from Midas")
end)

test("suffix variants: plain gear still routes by item ID; per-caller Auctionator mode still wins", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now
    W.items.classes[400], W.items.names[400] = 4, "Plain Robe"
    W.mData.current[400], W.mData.lastSeen[400] = 222, W.now
    local plain = "|cffffffff|Hitem:400::::::::|h[Plain Robe]|h|r"
    W.aData.dbKeys[plain] = { "400" }
    eq(v1().GetAuctionPriceByItemLink("Syndicator", plain), 222)
    W.ns.SetCaller("OneForAll", "mode", "auctionator")
    eq(v1().GetAuctionPriceByItemLink("OneForAll", VARIANT), 777, "pass-through caller gets Auctionator's variant")
end)

test("/pactolus item <variant link> shows the variant key and both sources", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now
    v1().GetAuctionPriceByItemLink("Syndicator", VARIANT) -- makes Syndicator a seen caller
    W.printed = {}
    W.ns.HandleSlash("item " .. VARIANT)
    local out = table.concat(W.printed, "\n")
    check(out:find("gr:500:35", 1, true), "variant key shown: " .. out)
    check(out:find("Any suffix (cheapest of all variants): Auctionator", 1, true), "any-suffix line: " .. out)
    check(out:find("Syndicator: midas", 1, true), "decision for the caller shown: " .. out)
    eq(#W.errors, 0)
end)

---------------------------------------------------------------------------
-- sanity guard, misses, greeting
---------------------------------------------------------------------------
test("sanity guard: a freak low current price is lifted to the fair price", function()
    boot()
    W.mData.current[10], W.mData.fair[10], W.mData.lastSeen[10] = 100, 1000, W.now     -- 10% of fair: freak
    W.mData.current[11], W.mData.fair[11], W.mData.lastSeen[11] = 300, 1000, W.now     -- 30%: a real undercut
    W.mData.current[12], W.mData.lastSeen[12] = 5, W.now                                -- no fair price known
    W.mData.current[13], W.mData.fair[13], W.mData.lastSeen[13] = 250, 1000, W.now     -- exactly 75% below: not more
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 10), 1000, "freak -> fair")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 11), 300, "normal undercut kept")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 12), 5, "no fair price: nothing to compare")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 13), 250, "boundary is strict")
    eq(W.ns.guardHits, 1)
    W.ns.db.guard = false
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 10), 100, "guard off")
    W.ns.db.guard = true
    W.ns.db.guardBelow = 50
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 11), 1000, "threshold is adjustable")
    -- the number is the minus percent Midas shows: 135c against 207c is -35% below fair
    W.mData.current[15], W.mData.fair[15], W.mData.lastSeen[15] = 135, 207, W.now
    W.ns.db.guardBelow = 10
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 15), 207, "-35% is more than 10% below")
    W.ns.db.guardBelow = 40
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 15), 135, "-35% is not more than 40% below")
    W.ns.SetCaller("Mastercraft", "metric", "fair")
    W.mData.fair[14], W.mData.current[14], W.mData.lastSeen[14] = 700, 10, W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 14), 700, "fair metric untouched")
end)

test("sanity guard: also applies to the live metric and to suffix variants", function()
    variantWorld()
    W.ns.SetCaller("Syndicator", "metric", "live")
    W.mData.live["gr:500:35"] = { low = 50, time = W.now }
    W.mData.fair["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 900, W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 900, "variant live price lifted to its fair price")
end)

test("saved variables: guard, upper guard, variant and price-choice settings are repaired, clamped and kept", function()
    local ns = boot({ db = { guard = "yes", guardBelow = 1, welcome = false } })
    eq(ns.db.guard, true)
    eq(ns.db.guardBelow, ns.GUARD_MIN)
    eq(ns.db.welcome, false, "a saved false is kept")
    ns = boot({ db = { guardBelow = 500 } })
    eq(ns.db.guardBelow, ns.GUARD_MAX)
    ns = boot({ db = { guardBelow = "abc" } })
    eq(ns.db.guardBelow, ns.DEFAULTS.guardBelow)
    eq(ns.db.welcome, true, "default on")
    ns = boot({ db = { highGuard = "yes", highGuardAbove = 99999 } })
    eq(ns.db.highGuard, false)
    eq(ns.db.highGuardAbove, ns.HIGH_GUARD_MAX)
    ns = boot({ db = { highGuard = true, highGuardAbove = 3 } })
    eq(ns.db.highGuard, true)
    eq(ns.db.highGuardAbove, ns.HIGH_GUARD_MIN)
    ns = boot({ db = { variantFallback = "no", variantStaleDays = 0 } })
    eq(ns.db.variantFallback, true)
    eq(ns.db.variantStaleDays, ns.STALE_MIN)
    ns = boot({ db = { variantFallback = false, variantStaleDays = 99 } })
    eq(ns.db.variantFallback, false, "a saved false is kept")
    eq(ns.db.variantStaleDays, ns.STALE_MAX)
    ns = boot({ db = {} })
    eq(ns.db.variantStaleDays, ns.DEFAULTS.variantStaleDays)
    ns = boot({ db = { metric = "quick", callers = { a = { metric = "quick" } } } })
    eq(ns.db.metric, "quick", "a saved price choice survives")
    eq(ns.db.callers.a.metric, "quick")
end)

test("saved variables: 'percent of fair' guard values are converted, behaviour unchanged", function()
    local ns = boot({ db = { guardPercent = 10, highGuardPercent = 250 } })
    eq(ns.db.guardBelow, 90, "10% of fair is 90% below it")
    eq(ns.db.highGuardAbove, 150, "250% of fair is 150% above it")
    eq(ns.db.guardPercent, nil, "old key removed")
    eq(ns.db.highGuardPercent, nil, "old key removed")
    ns = boot({ db = { guardPercent = 25, highGuardPercent = 300 } })
    eq(ns.db.guardBelow, 75, "old default is the new default")
    eq(ns.db.highGuardAbove, 200, "old default is the new default")
    ns = boot({ db = { guardBelow = 30, guardPercent = 25, highGuardAbove = 40, highGuardPercent = 300 } })
    eq(ns.db.guardBelow, 30, "a new value wins over a leftover old one")
    eq(ns.db.highGuardAbove, 40)
    ns = boot({ db = { guardPercent = "abc", highGuardPercent = "abc" } })
    eq(ns.db.guardBelow, ns.DEFAULTS.guardBelow)
    eq(ns.db.highGuardAbove, ns.DEFAULTS.highGuardAbove)
end)

test("misses: items Midas has no price for are listed, most asked first", function()
    boot()
    W.mData.current[20], W.mData.lastSeen[20] = 50, W.now                        -- has a price: not a miss
    W.aData.prices[23] = 900                                                      -- Auctionator only
    v1().GetAuctionPriceByItemID("Mastercraft", 22)                               -- nobody has it
    for _ = 1, 3 do v1().GetAuctionPriceByItemID("Mastercraft", 23) end
    v1().GetAuctionPriceByItemID("Mastercraft", 20)
    local list = W.ns.MissList()
    eq(#list, 2)
    eq(list[1].id, 23); eq(list[1].n, 3); eq(list[1].auctionator, true)
    eq(list[2].id, 22); eq(list[2].auctionator, false)
    W.printed = {}
    W.ns.HandleSlash("misses")
    local out = table.concat(W.printed, "\n")
    check(out:find("x3", 1, true) and out:find("item 23", 1, true), "row shown: " .. out)
    check(out:find("no price anywhere", 1, true), "nobody row shown: " .. out)
    W.ns.HandleSlash("misses clear")
    eq(#W.ns.MissList(), 0)
    W.printed = {}
    W.ns.HandleSlash("misses")
    check(table.concat(W.printed):find("No misses yet", 1, true), "empty message")
end)

test("misses: not recorded while Midas is down, passed-through callers, or past the cap", function()
    boot()
    W.mData.ready = false                                    -- Midas not ready: everything would be a "miss"
    W.aData.prices[30] = 100
    v1().GetAuctionPriceByItemID("Mastercraft", 30)
    eq(#W.ns.MissList(), 0, "midas down is not a miss")
    W.mData.ready = true
    W.ns.SetCaller("OneForAll", "mode", "auctionator")
    v1().GetAuctionPriceByItemID("OneForAll", 30)
    eq(#W.ns.MissList(), 0, "pass-through callers never ask Midas")
    for id = 1000, 1000 + W.ns.MAX_MISSES + 20 do v1().GetAuctionPriceByItemID("Mastercraft", id) end
    eq(W.ns.missCount, W.ns.MAX_MISSES, "capped")
end)

test("misses: a suffix variant is recorded under its variant key", function()
    variantWorld()                                           -- Midas has the base item but not this variant
    v1().GetAuctionPriceByItemLink("Syndicator", VARIANT)
    local list = W.ns.MissList()
    eq(#list, 1)
    eq(list[1].key, "gr:500:35")
    eq(list[1].auctionator, true)
end)

local function greetings(opts, prep)
    local ns = boot(opts)
    if prep then prep(ns) end
    W.printed = {}
    ns.ShowWelcome(false)
    return ns, table.concat(W.printed, "\n")
end

test("greeting: says how Pactolus is doing, in each situation", function()
    local ns, out = greetings({})
    check(out:find(ns.L.WELCOME_OK, 1, true), "ok: " .. out)
    check(out:find(ns.L.WELCOME_HINT, 1, true), "hint")
    ns, out = greetings({}, function(n) n.orig.RegisterForDBUpdate = nil end)
    check(out:find(ns.L.WELCOME_NO_UPDATES, 1, true), "no update callback: " .. out)
    ns, out = greetings({}, function() W.mData.ready = false end)
    check(out:find(ns.L.WELCOME_MIDAS_WARMING, 1, true), "midas warming: " .. out)
    ns, out = greetings({ noMidas = true })
    check(out:find(ns.L.WELCOME_NO_MIDAS, 1, true), "no midas: " .. out)
    ns, out = greetings({ noAuctionator = true, db = { standalone = false } })
    check(out:find(ns.L.WELCOME_NO_AUCTIONATOR, 1, true), "no auctionator: " .. out)
    ns, out = greetings({ noAuctionator = true })
    check(out:find(ns.L.WELCOME_STANDALONE, 1, true), "midas only: " .. out)
    ns, out = greetings({ noAuctionator = true, noMidas = true })
    check(out:find(ns.L.WELCOME_NEITHER, 1, true), "neither: " .. out)
    check(not out:find(ns.L.WELCOME_NO_MIDAS, 1, true), "and not the Midas-only message")
    ns, out = greetings({}, function(n) n.db.enabled = false end)
    check(out:find(ns.L.WELCOME_OFF, 1, true), "switched off: " .. out)
end)

test("greeting: default on, can be switched off, shown a few seconds after login but not after /reload", function()
    local ns = boot()
    W.printed = {}
    runTimers()                                              -- the login timer from boot()
    check(table.concat(W.printed, "\n"):find(ns.L.WELCOME_OK, 1, true), "shown after login")
    W.printed = {}
    ns.HandleSlash("welcome off")
    eq(ns.db.welcome, false)
    runTimers()
    ns.ShowWelcome(false)
    check(not table.concat(W.printed, "\n"):find(ns.L.WELCOME_OK, 1, true), "hidden when off")
    W.printed = {}
    ns.HandleSlash("welcome")                                -- asking for it shows it anyway
    check(table.concat(W.printed, "\n"):find(ns.L.WELCOME_OK, 1, true), "forced")
    ns.HandleSlash("welcome on")
    eq(ns.db.welcome, true)
    -- after /reload (isReloadingUi) no greeting is scheduled
    W.timers = {}
    fireEvent("PLAYER_LOGIN", false, true)
    eq(#W.timers, 0, "no timer after reload")
end)

test("upper price guard: off by default; on, an inflated price is lowered to the fair price", function()
    boot()
    W.mData.current[20], W.mData.fair[20], W.mData.lastSeen[20] = 9000, 1000, W.now    -- +800% above fair: inflated
    W.mData.current[21], W.mData.fair[21], W.mData.lastSeen[21] = 3000, 1000, W.now    -- exactly +200%: not more
    W.mData.current[22], W.mData.lastSeen[22] = 9000, W.now                             -- no fair price known
    eq(W.ns.db.highGuard, false, "off by default")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 20), 9000, "off: untouched")
    W.ns.db.highGuard = true
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 20), 1000, "inflated -> fair")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 21), 3000, "boundary is strict")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 22), 9000, "no fair price: nothing to compare")
    eq(W.ns.reasonCounts.highguard, 1, "counted")
    W.ns.db.highGuardAbove = 100
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 21), 1000, "limit is adjustable")
    -- the number is the plus percent Midas shows: 13c against 6c is above +100%, not above +150%
    W.mData.current[23], W.mData.fair[23], W.mData.lastSeen[23] = 13, 6, W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 23), 6, "more than 100% above")
    W.ns.db.highGuardAbove = 150
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 23), 13, "not more than 150% above")
    W.ns.db.highGuardAbove = 100
    W.ns.db.guard = false
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 20), 1000, "independent of the low-price guard")
    W.mData.live[20] = { low = 8000, time = W.now }
    W.ns.SetCaller("Mastercraft", "metric", "live")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 20), 1000, "live metric too")
    W.printed = {}
    W.ns.HandleSlash("status")
    check(table.concat(W.printed, "\n"):find("Upper price guard", 1, true), "status line")
    eq(#W.errors, 0, "no errors")
end)

test("both price guards apply as soon as their setting changes, and routed callers are told", function()
    local ns = boot({ settings = true })
    W.mData.current[30], W.mData.fair[30], W.mData.lastSeen[30] = 9000, 1000, W.now   -- inflated
    W.mData.current[31], W.mData.fair[31], W.mData.lastSeen[31] = 100, 1000, W.now    -- freak low
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    runTimers()
    calls = 0
    local function change(key, value)
        for _, s in ipairs(W.settingsLog.settings) do
            if s.key == key then
                ns.db[key] = value -- as the Settings system does, before the callback
                s.cb(s, value)
                runTimers()
                return
            end
        end
        error("no setting " .. key)
    end
    local function price(id) return v1().GetAuctionPriceByItemID("Mastercraft", id) end
    eq(price(30), 9000)
    change("highGuard", true)
    eq(price(30), 1000, "upper guard on")
    change("highGuardAbove", 900)
    eq(price(30), 9000, "limit raised above the price")
    change("highGuard", false)
    eq(price(31), 1000)
    change("guard", false)
    eq(price(31), 100, "low guard off")
    change("guard", true)
    eq(price(31), 1000, "low guard on")
    eq(calls, 5, "told after every change")
end)

test("status shows the guard and Midas' last scan; help lists every command", function()
    local ns = boot()
    local function say(command)
        W.printed = {}
        ns.HandleSlash(command)
        return table.concat(W.printed, "\n")
    end
    check(say("status"):find("Sanity guard", 1, true), "guard line")
    check(say("status"):find(ns.L.STATUS_NO_SCAN, 1, true), "no scan yet")
    W.mData.lastScan = W.now - 3600
    check(say("status"):find("Midas last own scan:", 1, true), "scan line")
    local out = say("nonsense")
    for _, cmd in ipairs({ "callers", "status", "item", "on | off", "misses", "welcome", "badge" }) do
        check(out:find("/pactolus " .. cmd, 1, true), "help lists " .. cmd .. ": " .. out)
    end
end)

test("variant fallback: old variant data yields to a fresher any-suffix price", function()
    variantWorld()
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now - 10 * DAY   -- variant last seen 10 days ago
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 333, "base price: seen today, variant is 10 days old")
    eq(W.ns.variantHits, 1)
    W.mData.lastSeen["gr:500:35"] = W.now - 3 * DAY
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 555, "3 days: within the 7-day limit")
    W.mData.lastSeen["gr:500:35"] = W.now - 10 * DAY
    W.mData.lastSeen[500] = W.now - 12 * DAY                                             -- base is older still
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 555, "base not fresher: keep the variant")
    W.mData.lastSeen[500] = W.now
    W.ns.db.variantFallback = false
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 555, "setting off")
    W.ns.db.variantFallback, W.ns.db.variantStaleDays = true, 2
    W.mData.lastSeen["gr:500:35"] = W.now - 3 * DAY
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 333, "limit is adjustable")
    eq(v1().GetAuctionPriceByItemID("Syndicator", 500), 333, "by item ID is the base item as before")
end)

test("variant fallback: a variant nobody has is answered with the any-suffix price", function()
    variantWorld()
    W.aData.prices[500], W.aData.linkPrices = nil, nil                                  -- Auctionator has nothing either
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 333, "Midas base price")
    eq(W.ns.variantHits, 1)
    W.ns.db.variantFallback = false
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), nil, "setting off: nothing to answer, Auctionator says nil")
end)

test("bad arguments still raise Auctionator's own errors", function()
    boot()
    local ok, err = pcall(v1().GetAuctionPriceByItemID, "Mastercraft", "100")
    check(not ok and tostring(err):match("Usage Auctionator.API.v1.GetAuctionPriceByItemID"), "usage error: " .. tostring(err))
    ok, err = pcall(v1().GetAuctionPriceByItemID, "", 100)
    check(not ok and tostring(err):match("Invalid callerID"), "callerID error: " .. tostring(err))
    ok, err = pcall(v1().GetAuctionPriceByItemLink, "Mastercraft", 100)
    check(not ok and tostring(err):match("Usage"), "link usage error")
end)

test("RegisterForDBUpdate: Auctionator keeps its subscription; Midas events reach routed callers once", function()
    boot()
    local mc, syn, boom = 0, 0, 0
    v1().RegisterForDBUpdate("Mastercraft", function() mc = mc + 1 end)
    v1().RegisterForDBUpdate("Syndicator", function() syn = syn + 1 end)
    v1().RegisterForDBUpdate("Faulty", function() boom = boom + 1 error("callback broke") end)
    eq(#W.aData.dbListeners, 3, "Auctionator still received all three")
    W.ns.SetCaller("Syndicator", "mode", "auctionator")
    runTimers()
    mc, syn, boom = 0, 0, 0
    W.errors = {}

    W.mData.fire("SCAN_COMPLETE")
    W.mData.fire("IMPORT_COMPLETE")
    W.mData.fire("SCAN_COMPLETE")
    eq(runTimers(), 1, "three events coalesce into one timer")
    eq(mc, 1, "routed caller called once")
    eq(syn, 0, "pass-through caller not called")
    eq(boom, 1, "faulty callback ran")
    eq(#W.errors, 1, "its error was trapped and reported")
    check(W.errors[1]:match("callback broke"), "error text")
end)

test("price metric: quick sell is opt-in, per caller or default, and falls back to current", function()
    boot()
    W.mData.current[100], W.mData.fair[100], W.mData.quick[100] = 4000, 4500, 3920
    W.mData.lastSeen[100] = W.now
    eq(W.ns.DEFAULTS.metric, "current", "not the default")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "off until chosen")
    W.ns.SetCaller("Mastercraft", "metric", "quick")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 3920, "per caller")
    eq(v1().GetAuctionPriceByItemID("OneForAll", 100), 4000, "other callers unchanged")
    W.mData.quick[100] = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "no quick price: current")
    _G.MidasAPI.GetQuickSellPrice = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "a Midas without quick sell: current")
    eq(#W.errors, 0, "no errors")
end)

test("RegisterForDBUpdate: a Midas Quick Scan (SCAN_STOPPED only) reaches routed callers", function()
    boot()
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    runTimers()
    calls = 0
    W.mData.fire("SCAN_STOPPED")
    runTimers()
    eq(calls, 1, "quick scan relayed")
    W.mData.fire("SCAN_COMPLETE")
    W.mData.fire("SCAN_STOPPED")
    runTimers()
    eq(calls, 2, "a full scan's two events are one callback")
end)

test("RegisterForDBUpdate: a full or price scan that stored nothing is not announced", function()
    boot()
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    runTimers()
    calls = 0
    for _, kind in ipairs({ "full", "price" }) do
        W.mData.fire("SCAN_STOPPED", { kind = kind })
        runTimers()
        eq(calls, 0, "aborted " .. kind .. " scan is silent")
    end
    W.mData.fire("SCAN_STOPPED", { kind = "quick" })
    runTimers()
    eq(calls, 1, "a quick scan is relayed")
    W.mData.fire("SCAN_COMPLETE")
    W.mData.fire("SCAN_STOPPED", { kind = "full" })
    runTimers()
    eq(calls, 2, "a stored full scan is relayed once")
end)

test("RegisterForDBUpdate: closing the auction house refreshes routed callers once", function()
    boot()
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    runTimers()
    calls = 0
    W.mData.fire("AH_CLOSED")
    W.mData.fire("AH_CLOSED")
    runTimers()
    eq(calls, 1, "one callback per close")
end)

test("RegisterForDBUpdate: the same caller and function is kept once; Auctionator still hears every call", function()
    boot()
    local n, other, twin = 0, 0, 0
    local function cb() n = n + 1 end
    v1().RegisterForDBUpdate("Mastercraft", cb)
    v1().RegisterForDBUpdate("Mastercraft", cb)
    v1().RegisterForDBUpdate("Mastercraft", function() other = other + 1 end) -- another function: legitimate
    v1().RegisterForDBUpdate("Syndicator", cb)                                -- the same function, another caller
    eq(#W.aData.dbListeners, 4, "Auctionator got all four calls, as before")
    eq(W.ns.listenerCount(), 3, "the repeat was not kept")
    runTimers()
    n, other = 0, 0
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(n, 2, "cb once per caller that registered it")
    eq(other, 1, "the other function still runs")
    -- a refused repeat is still validated by Auctionator
    local ok = pcall(v1().RegisterForDBUpdate, "Mastercraft", "nope")
    check(not ok, "bad arguments still raise Auctionator's error")
    eq(W.ns.listenerCount(), 3, "and keep nothing")
end)

test("RegisterForDBUpdate: one caller cannot crowd the others out", function()
    boot()
    local ran = { fresh = 0, other = 0 }
    -- a caller that registers a new inline function every time (function identity cannot catch it)
    for _ = 1, 40 do v1().RegisterForDBUpdate("Noisy", function() ran.fresh = ran.fresh + 1 end) end
    eq(W.ns.listenerCount(), 8, "at most 8 listeners per caller")
    v1().RegisterForDBUpdate("Syndicator", function() ran.other = ran.other + 1 end)
    eq(W.ns.listenerCount(), 9, "another caller is unaffected")
    runTimers()
    ran.fresh, ran.other = 0, 0
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(ran.fresh, 8, "the caller's newest 8 run")
    eq(ran.other, 1, "the other caller runs")
    -- many different callers still fill the overall cap and stop there
    for i = 1, 300 do v1().RegisterForDBUpdate("Addon" .. i, function() end) end
    eq(W.ns.listenerCount(), 256, "the overall cap holds")
end)

test("READY is relayed only to callers answered while Midas was not ready", function()
    boot()
    runTimers()
    local calls = { Mastercraft = 0, Syndicator = 0, ["Reagent search"] = 0 }
    for id in pairs(calls) do v1().RegisterForDBUpdate(id, function() calls[id] = calls[id] + 1 end) end
    W.mData.ready = false                                      -- login: Midas has not loaded its data yet
    W.aData.prices[100], W.aData.ages[100] = 5000, 1
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000, "answered from Auctionator meanwhile")
    W.mData.ready = true
    W.mData.fire("READY")
    runTimers()
    eq(calls.Mastercraft, 1, "its answer is out of date: told")
    eq(calls.Syndicator, 0, "never asked while Midas was down: nothing to refresh")
    eq(calls["Reagent search"], 0, "a listener that never asked is not told either")
    W.mData.fire("READY")
    runTimers()
    eq(calls.Mastercraft, 1, "told once: the mark is cleared")
    -- the scan itself is a data change for everyone routed
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(calls.Mastercraft + calls.Syndicator + calls["Reagent search"], 4, "a scan reaches all three")
end)

test("READY together with a data event in one window reaches everyone", function()
    boot()
    runTimers()
    local mc, syn = 0, 0
    v1().RegisterForDBUpdate("Mastercraft", function() mc = mc + 1 end)
    v1().RegisterForDBUpdate("Syndicator", function() syn = syn + 1 end)
    W.mData.fire("READY")
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(mc, 1)
    eq(syn, 1, "a data change reaches all")
end)

test("server prices at login: only callers already answered are told", function()
    boot()
    runTimers()
    local calls = { Mastercraft = 0, OneForAll = 0 }
    for id in pairs(calls) do v1().RegisterForDBUpdate(id, function() calls[id] = calls[id] + 1 end) end
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    W.mData.fire("READY")
    W.mData.fire("SERVER_PRICES_LOADED")
    runTimers()
    eq(calls.Mastercraft, 1, "answered before the server prices: told")
    eq(calls.OneForAll, 0, "never asked: not told")
    W.mData.fire("SERVER_PRICES_LOADED")
    runTimers()
    eq(calls.Mastercraft, 1, "told once")
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(calls.OneForAll, 1, "a scan still reaches everyone")
end)

test("server prices at login: too many callers to track tells every routed caller", function()
    boot()
    runTimers()
    local quiet = 0
    v1().RegisterForDBUpdate("Quiet listener", function() quiet = quiet + 1 end)
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    for i = 1, 70 do v1().GetAuctionPriceByItemID("Addon" .. i, 100) end
    W.mData.fire("SERVER_PRICES_LOADED")
    runTimers()
    eq(quiet, 1)
end)

test("suffix variants: another client language is priced through Auctionator's numeric key", function()
    variantWorld()
    W.items.names[500], W.items.linkNames[VARIANT] = "Robe (de)", "Robe (de) des Hierophanten"
    W.mData.current["gr:500:35"], W.mData.lastSeen["gr:500:35"] = 555, W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", VARIANT), 555, "the number, not the translated name")
end)

test("callers page: Auctionator's own two callers are named for what they are", function()
    local ns = boot({ settings = true })
    _G.AUCTIONATOR_L_REAGENT_SEARCH = "Reagenziensuche"
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("Auctionator", 100), 4000, "disenchant materials are priced by Midas")
    v1().GetAuctionPriceByItemID("Reagenziensuche", 100)
    local f = W.settingsLog.canvas
    f.scripts.OnShow(f)
    eq(ns.CallerLabel("Auctionator"), "Auctionator (disenchant)")
    eq(ns.CallerLabel("Reagenziensuche"), "Reagenziensuche (crafting)")
    eq(ns.CallerLabel("Mastercraft"), "Mastercraft")
    local onPage = {}
    for _, fr in ipairs(W.frames) do
        for _, fs in ipairs(rawget(fr, "strings") or {}) do if rawget(fs, "text") then onPage[fs.text] = true end end
    end
    check(onPage["Auctionator (disenchant)"], "the page uses the label")
    check(onPage["Reagenziensuche (crafting)"], "the page uses the label")
end)

test("READY: more callers than can be tracked falls back to telling every routed caller", function()
    boot()
    runTimers()
    local quiet = 0
    v1().RegisterForDBUpdate("Quiet listener", function() quiet = quiet + 1 end)
    W.mData.ready = false
    for i = 1, 70 do v1().GetAuctionPriceByItemID("Addon" .. i, 100) end
    W.mData.ready = true
    W.mData.fire("READY")
    runTimers()
    eq(quiet, 1, "overflow: the safe side")
end)

test("decision trace: status counts the reason of every price answer, /pactolus item names it", function()
    local ns = boot()
    W.items.classes[100], W.items.classes[101], W.items.classes[102] = 0, 0, 0
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now           -- Midas
    W.aData.prices[101], W.aData.ages[101] = 800, 1                     -- only Auctionator
    v1().GetAuctionPriceByItemID("Mastercraft", 100)
    v1().GetAuctionPriceByItemID("Mastercraft", 100)
    v1().GetAuctionPriceByItemID("Mastercraft", 101)
    v1().GetAuctionPriceByItemID("Mastercraft", 102)                    -- nobody
    W.mData.ready = false
    v1().GetAuctionPriceByItemID("Mastercraft", 101)
    W.mData.ready = true
    v1().GetAuctionAgeByItemID("Mastercraft", 100)                      -- ages are not counted
    eq(ns.reasonCounts.midas, 2)
    eq(ns.reasonCounts.nomidas, 1)
    eq(ns.reasonCounts.none, 1)
    eq(ns.reasonCounts.midasdown, 1)
    W.printed = {}
    ns.HandleSlash("status")
    local out = table.concat(W.printed, "\n")
    check(out:find("Midas 2, Auctionator (no Midas price) 1, Auctionator (Midas not ready) 1, no price anywhere 1", 1, true), "status line: " .. out)
    W.printed = {}
    ns.HandleSlash("item 101")
    check(table.concat(W.printed, "\n"):find("(" .. ns.L.REASON_nomidas .. ")", 1, true), "item names the reason")
end)

test("listen-only callers are relayed updates but not listed as callers", function()
    boot()
    local calls = 0
    v1().RegisterForDBUpdate("Reagent search", function() calls = calls + 1 end)
    check(W.ns.db.callers["Reagent search"] == nil, "not recorded")
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(calls, 1, "still relayed")
    check(W.ns.db.callers["Reagent search"] == nil, "still not recorded")
end)

test("changing a caller, resetting or switching on tells routed callers", function()
    local ns = boot()
    local mc, other = 0, 0
    v1().RegisterForDBUpdate("Mastercraft", function() mc = mc + 1 end)
    v1().RegisterForDBUpdate("OneForAll", function() other = other + 1 end)
    local function after(action)
        runTimers()
        mc, other = 0, 0
        action()
        runTimers()
        return mc, other
    end
    local a, b = after(function() ns.SetCaller("Mastercraft", "metric", "fair") end)
    eq(a, 1, "the changed caller, once"); eq(b, 1, "and the other routed callers")
    a, b = after(function() ns.ResetCallers() end)
    eq(a, 1, "reset"); eq(b, 1, "reset")
    a = after(function() ns.HandleSlash("off") end)
    eq(a, 0, "off: nothing is relayed")
    a, b = after(function() ns.HandleSlash("on") end)
    eq(a, 1, "on"); eq(b, 1, "on")
end)

test("secret callerIDs pass through untouched", function()
    boot()
    _G.issecretvalue = function(v) return v == "SECRET" end
    W.aData.prices[100] = 5000
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("SECRET", 100), 5000)
    check(W.ns.db.callers.SECRET == nil, "secret id not recorded")
end)

test("saved variables: junk is repaired, a saved false is respected", function()
    local ns = boot({ db = { enabled = false, defaultMode = "bogus", metric = 5, policy = {}, staleDays = 999,
        callers = { a = { mode = "bad", metric = "fair", seen = "x" }, b = "str", [5] = {} } } })
    local db = ns.db
    eq(db.enabled, false, "false kept")
    eq(db.defaultMode, "midas")
    eq(db.metric, "current")
    eq(db.policy, "unlessStale")
    eq(db.staleDays, 30, "clamped")
    eq(db.callers.a.mode, nil)
    eq(db.callers.a.metric, "fair")
    eq(db.callers.a.seen, nil)
    eq(db.callers.b, nil)
    eq(db.callers[5], nil)
    ns = boot({ db = { metric = "bogus", policy = "bogus", callers = { a = { metric = "bogus", addon = "x" } } } })
    eq(ns.db.metric, "current", "an unknown string is repaired too")
    eq(ns.db.policy, "unlessStale")
    eq(ns.db.callers.a.metric, nil)
    eq(ns.db.callers.a.addon, "x", "a good value is kept")

    ns = boot({ db = { defaultMode = "auctionator", policy = "freshest", metric = "live" } })
    eq(ns.db.defaultMode, "auctionator", "saved choices survive the repair")
    eq(ns.db.policy, "freshest")
    eq(ns.db.metric, "live")
end)

test("auto-recorded callers are capped", function()
    local ns = boot()
    local long = string.rep("x", ns.MAX_ID_LENGTH + 1)
    eq((ns.Route(long)), "current", "an overlong id is still routed")
    check(ns.db.callers[long] == nil, "overlong id not recorded")
    for i = 1, 100 do ns.Route("Caller" .. i) end
    local n = 0
    for _ in pairs(ns.db.callers) do n = n + 1 end
    eq(n, ns.MAX_CALLERS, "cap")
end)

test("Auctionator without Midas: everything passes through", function()
    boot({ noMidas = true })
    W.aData.prices[100] = 5000
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 5000)
end)

test("Midas without Auctionator: events hooked, no wrapper", function()
    local ns = boot({ noAuctionator = true, db = { standalone = false } })
    eq(ns.IsInstalled(), false)
    eq(ns.IsMidasHooked(), true)
    eq(rawget(_G, "Auctionator"), nil, "setting off: no stand-in is created")
end)

test("Auctionator loading after Pactolus is picked up", function()
    local ns = newWorld({ noAuctionator = true, db = { standalone = false } })
    fireEvent("ADDON_LOADED", "Pactolus")
    eq(ns.IsInstalled(), false)
    _G.Auctionator = makeAuctionator(W.aData)
    fireEvent("ADDON_LOADED", "Auctionator")
    eq(ns.IsInstalled(), true)
    eq(#ns.wrapped, 7)
end)

test("standalone: without Auctionator, Midas answers through a stand-in Auctionator API", function()
    local ns = boot({ noAuctionator = true })
    check(ns.standalone, "stand-in active")
    check(ns.IsInstalled(), "wrappers installed on it")
    eq(#ns.wrapped, 7)
    eq(#ns.missing, 0)
    check(_G.Auctionator.PactolusStandalone, "marked as ours")
    W.items.classes[100] = 0
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now - 3600
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    eq(v1().GetAuctionPriceByItemLink("Syndicator", "|cffffffff|Hitem:100::::::::|h[x]|h|r"), 4000, "by link")
    -- random-suffix gear: without Auctionator's key helper the variant key comes from the link's own name
    local variant = "|cffffffff|Hitem:400::::::::|h[Plain Robe of the Boar]|h|r"
    W.items.classes[400], W.items.names[400], W.items.linkNames[variant] = 4, "Plain Robe", "Plain Robe of the Boar"
    W.mData.current[400], W.mData.lastSeen[400] = 900, W.now
    W.mData.current["gr:400:of the Boar"], W.mData.lastSeen["gr:400:of the Boar"] = 1500, W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", variant), 1500, "variant: its own price, not the base item's")
    eq(v1().GetAuctionAgeByItemLink("Syndicator", variant), 0, "and its own age")
    eq(v1().GetAuctionPriceByItemID("Syndicator", 400), 900, "the plain item is still priced")
    local unknown = "|cffffffff|Hitem:400::::::::|h[Plain Robe of the Zebra]|h|r"
    W.items.linkNames[unknown] = "Plain Robe of the Zebra"
    eq(v1().GetAuctionPriceByItemLink("Syndicator", unknown), 900, "a suffix Midas has no series for: the any-suffix price")
    W.ns.db.variantFallback = false
    eq(v1().GetAuctionPriceByItemLink("Syndicator", unknown), nil, "unless that fallback is switched off")
    W.ns.db.variantFallback = true
    W.mData.lastSeen["gr:400:of the Boar"] = W.now - (W.ns.db.variantStaleDays + 2) * DAY
    W.mData.lastSeen[400] = W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", variant), 900, "stale variant: the variant settings apply here too")
    -- the link's own text names the suffix even when the client API names the base item
    local shown = "|cffffffff|Hitem:400::::::::|h[Plain Robe of the Boar]|h|r"
    W.items.linkNames[shown] = nil
    W.mData.lastSeen["gr:400:of the Boar"] = W.now
    eq(v1().GetAuctionPriceByItemLink("Syndicator", shown), 1500, "name read from the link text")
    eq(v1().GetAuctionAgeByItemID("OneForAll", 100), 0, "age from Midas")
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 100), true)
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 101), nil, "unknown item: nil, no error")
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 101), nil)
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 101), false)
    ns.SetCaller("Syndicator", "mode", "auctionator")
    eq(v1().GetAuctionPriceByItemID("Syndicator", 100), 4000, "no real Auctionator: a caller set to it still gets Midas")
    eq(ns.db.callers.Syndicator.mode, "auctionator", "the saved choice is kept")
    eq(#W.errors, 0, "no errors")
end)

test("standalone: update callbacks still fire when Midas reports new prices", function()
    boot({ noAuctionator = true })
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(calls, 1)
end)

test("standalone: without Midas there is no stand-in, and nothing raises", function()
    local ns = boot({ noAuctionator = true, noMidas = true })
    eq(ns.standalone, false, "nothing to stand in with")
    eq(rawget(_G, "Auctionator"), nil, "no Auctionator global is created")
    eq(ns.IsInstalled(), false)
    ns.HandleSlash("status")
    ns.HandleSlash("item 100")
    fireEvent("PLAYER_LOGIN")
    eq(#W.errors, 0)
end)

test("standalone: Midas loading after Pactolus brings the stand-in up", function()
    local ns = boot({ noAuctionator = true, noMidas = true })
    eq(rawget(_G, "Auctionator"), nil)
    _G.MidasAPI = makeMidas(W.mData)
    fireEvent("ADDON_LOADED", "Midas")
    eq(ns.standalone, true, "after Midas' own load")
    eq(#ns.wrapped, 7)
    W.items.classes[100] = 0
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    local calls = 0
    v1().RegisterForDBUpdate("Mastercraft", function() calls = calls + 1 end)
    W.mData.fire("SCAN_COMPLETE")
    runTimers()
    eq(calls, 1, "and its events are hooked")
    -- or at login, when no later addon load event came
    ns = boot({ noAuctionator = true, noMidas = true })
    _G.MidasAPI = makeMidas(W.mData)
    fireEvent("PLAYER_LOGIN")
    eq(ns.standalone, true, "at login")
end)

test("callers: without a real Auctionator every source is Midas and the page says so", function()
    local ns = boot({ noAuctionator = true, settings = true })
    eq(ns.HasRealAuctionator(), false)
    local f = W.settingsLog.canvas
    f.scripts.OnShow(f)
    local buttons = {}
    for _, fr in ipairs(W.frames) do
        if fr.template == "UIPanelButtonTemplate" then buttons[#buttons + 1] = fr end
    end
    local source1 = buttons[1]
    eq(source1.text, ns.L.MODE_MIDAS_ONLY)
    eq(source1.enabled, false, "the source button is disabled")
    source1.scripts.OnClick(source1)
    eq(ns.db.callers.ForeverFishing and ns.db.callers.ForeverFishing.mode, nil, "a click changes nothing")
    ns.db.defaultMode = "auctionator"
    eq((ns.CallerSettings("Mastercraft")), "midas", "the default source is ignored too")
    ns.db.defaultMode = "midas"
    -- with a real Auctionator the page works as before
    _G.Auctionator = makeAuctionator(W.aData)
    f.scripts.OnShow(f)
    eq(source1.enabled, true)
    eq(source1.text, "Default (Midas)")
end)

test("standalone: the real Auctionator loading later takes over from the stand-in", function()
    local ns = boot({ noAuctionator = true })
    check(ns.standalone, "stand-in first")
    _G.Auctionator = makeAuctionator(W.aData)
    fireEvent("ADDON_LOADED", "Auctionator")
    eq(ns.standalone, false)
    eq(#ns.wrapped, 7)
    W.aData.prices[200], W.aData.ages[200] = 700, 1
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 200), 700, "falls back to the real Auctionator again")
    W.aData.prices[100] = 5000
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "the real Auctionator's functions are wrapped")
end)

test("standalone: status says so, and only the stand-in global is written", function()
    local ns = boot({ noAuctionator = true })
    W.printed = {}
    ns.HandleSlash("status")
    check(table.concat(W.printed, "\n"):find(ns.L.STATUS_STANDALONE, 1, true), "status line")
    local allowed = { SLASH_PACTOLUS1 = true, PactolusDB = true, Auctionator = true }
    for _, name in ipairs(W.globalWrites) do check(allowed[name], "writes global " .. name) end
end)

test("wrapping twice does not stack", function()
    local ns = boot()
    local before = v1().GetAuctionPriceByItemID
    ns.InstallWrappers()
    fireEvent("PLAYER_LOGIN")
    eq(v1().GetAuctionPriceByItemID, before, "same function")
end)

test("a function missing from Auctionator is skipped and reported", function()
    newWorld()
    -- rebuild without RegisterForDBUpdate before loading
    for _, k in ipairs({ "Auctionator" }) do _G[k] = nil end
    local A = makeAuctionator(W.aData)
    A.API.v1.RegisterForDBUpdate = nil
    _G.Auctionator = A
    local ns = {}
    for _, file in ipairs(FILES) do assert(loadfile(file))("Pactolus", ns) end
    W.ns = ns
    fireEvent("ADDON_LOADED", "Pactolus")
    eq(#ns.wrapped, 6)
    eq(ns.missing[1], "RegisterForDBUpdate")
end)

test("options: category, settings, dropdowns, slider and Callers page register", function()
    local ns = boot({ settings = true })
    check(ns.OptionsAvailable(), "registered")
    local log = W.settingsLog
    eq(log.category.name, "Pactolus")
    eq(log.registered, log.category)
    eq(#log.settings, 17, "fourteen global settings and three for ForeverFishing")
    local keys = {}
    for _, s in ipairs(log.settings) do
        keys[s.key] = true
        eq(s.tbl, (s.key == "ahCut" or s.key == "ahCut15" or s.key == "ahBadge") and ns.db.modules.ForeverFishing or ns.db, "bound to the saved table")
    end
    for _, k in ipairs({ "enabled", "defaultMode", "metric", "policy", "staleDays", "guard", "guardBelow", "highGuard", "highGuardAbove", "depthUnits", "variantFallback", "variantStaleDays", "standalone", "welcome" }) do check(keys[k], k) end
    eq(#log.sliders, 5, "stale days, both guard percents, variant days and cheapest units sliders")
    eq(log.sliders[2].lo, 5)
    eq(log.sliders[2].hi, 90)
    eq(log.sliders[3].lo, 10)
    eq(log.sliders[3].hi, 900)
    eq(#log.dropdowns, 3)
    eq(log.checkboxes, 9, "nine checkboxes, ForeverFishing's three included")
    for i, set in ipairs({ ns.MODES, ns.METRICS, ns.POLICIES }) do
        local offered, wanted = {}, {}
        for _, choice in ipairs(log.dropdowns[i]) do offered[#offered + 1] = choice.value end
        for value in pairs(set) do wanted[#wanted + 1] = value end
        table.sort(offered)
        table.sort(wanted)
        eq(table.concat(offered, ","), table.concat(wanted, ","), "dropdown " .. i .. " offers every valid value")
    end
    eq(log.slider.lo, 1)
    eq(log.slider.hi, 30)
    check(log.canvas, "Callers canvas registered")
    -- a setting change notifies callers
    local mc = 0
    v1().RegisterForDBUpdate("Mastercraft", function() mc = mc + 1 end)
    runTimers()
    mc = 0
    -- the real Settings system writes the value into the bound table, then calls the callback
    ns.db.enabled = false
    log.settings[1]:cb(log.settings[1], false)
    runTimers()
    eq(mc, 0, "disabled: callers are not notified")
    ns.db.enabled = true
    ns.db.metric = "fair"
    log.settings[3]:cb(log.settings[3], "fair")
    runTimers()
    eq(mc, 1)
end)

test("options: building twice registers once; unavailable Settings API is tolerated", function()
    local ns = boot({ settings = true })
    local first = W.settingsLog.category
    ns.BuildOptions()
    eq(W.settingsLog.category, first)
    local ns2 = boot()      -- no Settings API
    eq(ns2.OptionsAvailable(), false)
    ns2.HandleSlash("")
    check(W.printed[#W.printed]:match("settings menu is not available"), "message printed")
end)

test("callers page: refresh, cycle source and price, reset", function()
    local ns = boot({ settings = true })
    local f = W.settingsLog.canvas
    f.scripts.OnShow(f)
    -- buttons created from UIPanelButtonTemplate: row source/metric pairs first, then prev/next/reset
    local buttons = {}
    for _, fr in ipairs(W.frames) do
        if fr.template == "UIPanelButtonTemplate" then buttons[#buttons + 1] = fr end
    end
    check(#buttons >= 23, "buttons: " .. #buttons)
    local source1, metric1 = buttons[1], buttons[2]     -- first row = ForeverFishing (alphabetical)
    eq(source1.text, "Default (Midas)")
    source1.scripts.OnClick(source1)
    eq(ns.db.callers.ForeverFishing.mode, "midas")
    source1.scripts.OnClick(source1)
    eq(ns.db.callers.ForeverFishing.mode, "auctionator")
    eq(source1.text, "Auctionator (pass-through)")
    source1.scripts.OnClick(source1)
    eq(ns.db.callers.ForeverFishing.mode, nil, "third click returns to default")
    metric1.scripts.OnClick(metric1)
    eq(ns.db.callers.ForeverFishing.metric, "current")
    metric1.scripts.OnClick(metric1)
    eq(ns.db.callers.ForeverFishing.metric, "fair")
    eq(metric1.text, ns.L.METRIC_FAIR, "the button shows the choice")
    -- reset needs two clicks
    local reset = buttons[#buttons]
    reset.scripts.OnClick(reset)
    eq(ns.db.callers.ForeverFishing.metric, "fair", "first click only arms")
    reset.scripts.OnClick(reset)
    eq(ns.db.callers.ForeverFishing.metric, nil, "second click resets")
    eq(metric1.text, string.format(ns.L.DEFAULT_FMT, ns.L.METRIC_CURRENT), "and the page redraws")
end)

test("callers page: rows show each caller's name and counts, and Next / Previous page through them", function()
    local ns = boot({ settings = true })
    for i = 1, 8 do v1().GetAuctionPriceByItemID("New" .. i, 1) end
    local f = W.settingsLog.canvas
    f.scripts.OnShow(f)
    -- the first string of each visible row frame is the caller's name, the second its counters
    local function shown()
        local names, stats = {}, {}
        for _, fr in ipairs(W.frames) do
            local strings = rawget(fr, "strings")
            if fr.kind == "Frame" and strings and #strings == 2 and fr.shown then
                names[#names + 1], stats[#stats + 1] = fr.strings[1].text, fr.strings[2].text
            end
        end
        return names, stats
    end
    local prev, nxt
    for _, fr in ipairs(W.frames) do
        if fr.text == ns.L.PREV then prev = fr elseif fr.text == ns.L.NEXT then nxt = fr end
    end
    local names, stats = shown()
    eq(#names, 10, "a full first page")
    eq(names[1], "ForeverFishing  " .. ns.L.NOT_SEEN)
    eq(names[3], "New1")
    eq(stats[1], "", "never asked: no counters")
    eq(stats[3], string.format(ns.L.STATS_FMT, 1, 0, 0, 0))
    eq(prev.enabled, false)
    nxt.scripts.OnClick(nxt)
    names = shown()
    eq(#names, 2, "the last two of twelve callers on page two")
    eq(names[1], "OneForAll  " .. ns.L.NOT_SEEN)
    eq(names[2], "Syndicator  " .. ns.L.NOT_SEEN)
    eq(nxt.enabled, false)
    prev.scripts.OnClick(prev)
    eq(#(shown()), 10, "back on page one")
end)

test("slash commands run without errors and print something useful", function()
    local ns = boot({ settings = true })
    W.aData.prices[100], W.aData.ages[100] = 5000, 2
    W.mData.current[100], W.mData.fair[100], W.mData.lastSeen[100] = 4000, 4400, W.now
    v1().GetAuctionPriceByItemID("Mastercraft", 100)
    W.printed = {}
    ns.HandleSlash("status")
    local text = table.concat(W.printed, "\n")
    check(text:match("Midas: ready"), "midas line")
    check(text:match("wrapped 7 functions"), "wrapped line")
    check(text:match("Mastercraft: midas, current"), "caller line")
    W.printed = {}
    ns.HandleSlash("item 100")
    text = table.concat(W.printed, "\n")
    check(text:match("Auctionator: 50s 00c"), "auctionator price: " .. text)
    check(text:match("current 40s 00c"), "midas current")
    check(text:match("%-> Mastercraft: midas"), "decision line")
    ns.HandleSlash("callers")
    eq(W.settingsLog.opened, 43, "callers subcategory opened")
    ns.HandleSlash("")
    eq(W.settingsLog.opened, 42, "root category opened")
    ns.HandleSlash("off")
    eq(ns.db.enabled, false)
    ns.HandleSlash("on")
    eq(ns.db.enabled, true)
    ns.HandleSlash("nonsense")
    eq(#W.errors, 0)
end)

test("no hard-coded user text outside Locale.lua", function()
    for _, file in ipairs({ "Options.lua", "Commands.lua" }) do
        for line in io.lines(file) do
            local code = line:gsub("%-%-.*$", "")
            -- any literal holding two words is prose (slash command syntax aside)
            for _, pattern in ipairs({ '"([^"]*)"', "'([^']*)'" }) do
                for lit in code:gmatch(pattern) do
                    if not lit:find("/pactolus", 1, true) and lit:find("%a%a+ +%a%a+") then
                        error(file .. " holds user text: " .. lit)
                    end
                end
            end
            -- and a single word handed straight to the screen
            for _, call in ipairs({ "ns%.Print%(", ":SetText%(", ":AddLine%(" }) do
                local lit = code:match(call .. "%s*[\"']([^\"']*)")
                if lit and lit:find("%a%a") and not lit:find("/pactolus", 1, true)
                    and not lit:find("Midas:", 1, true) and not lit:find("Auctionator:", 1, true) then
                    error(file .. " shows a literal: " .. lit)
                end
            end
        end
    end
end)

test("writes no global except its own (Blizzard globals stay untainted)", function()
    local ns = boot({ settings = true })
    ns.HandleSlash("status")
    ns.HandleSlash("callers")
    local allowed = { SLASH_PACTOLUS1 = true, PactolusDB = true }
    for _, name in ipairs(W.globalWrites) do
        check(allowed[name], "writes global " .. name .. " (taints it for Blizzard code)")
    end
    check(type(_G.SlashCmdList.PACTOLUS) == "function", "slash command registered as a key of SlashCmdList")
end)

test("loads without a SlashCmdList table (never creates the global)", function()
    newWorld({})
    _G.SlashCmdList = nil
    W.globalWrites = {}
    local ns = {}
    local real = _G
    for _, file in ipairs(FILES) do
        local chunk = assert(loadfile(file))
        chunk("Pactolus", ns)
    end
    check(rawget(_G, "SlashCmdList") == nil, "created the SlashCmdList global")
end)

test("missing locale key returns the key (never nil)", function()
    local ns = boot()
    eq(ns.L.DOES_NOT_EXIST, "DOES_NOT_EXIST")
    ns.RegisterLocale("deDE", { ADDON_TITLE = "X" })
    eq(ns.L.ADDON_TITLE, "Pactolus", "other locale ignored")
    ns.RegisterLocale("enUS", { NONE = "keine" })
    eq(ns.L.NONE, "keine", "matching locale applied")
end)

---------------------------------------------------------------------------
-- caller modules
---------------------------------------------------------------------------
local function ahCut(on)
    W.ns.CallerModules.Set("ForeverFishing", "ahCut", on)
end

test("caller module: the AH cut is off by default and changes only ForeverFishing", function()
    boot()
    W.mData.current[100], W.mData.lastSeen[100] = 4001, W.now
    eq(W.ns.db.modules.ForeverFishing.ahCut, false, "off by default")
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 4001, "off: untouched")
    ahCut(true)
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 3800, "5% off, rounded down")
    for _, id in ipairs({ "Mastercraft", "OneForAll", "Jettison", "Auctionator", "Reagent Search", "Syndicator", "New" }) do
        eq(v1().GetAuctionPriceByItemID(id, 100), 4001, id .. " never takes the cut")
    end
    eq(v1().GetAuctionAgeByItemID("ForeverFishing", 100), 0, "ages untouched")
    eq(v1().IsAuctionDataExactByItemID("ForeverFishing", 100), true, "exactness untouched")
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 101), nil, "no price stays nil")
end)

test("caller module: the AH cut covers every source of a price, not the master switch off", function()
    boot()
    ahCut(true)
    W.aData.prices[100] = 2000
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 1900, "Auctionator fallback")
    W.ns.SetCaller("ForeverFishing", "mode", "auctionator")
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 1900, "pass-through source")
    W.items.classes[100] = nil
    local link = "|cffffffff|Hitem:100::::::::|h[x]|h|r"
    eq(v1().GetAuctionPriceByItemLink("ForeverFishing", link), 1900, "by link")
    W.ns.db.enabled = false
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 2000, "Pactolus off: nothing changes")
    local ok, err = pcall(v1().GetAuctionPriceByItemID, "ForeverFishing", "100")
    check(not ok and tostring(err):match("Usage"), "usage error: " .. tostring(err))
end)

test("caller module: the AH cut is 15% when chosen, and only ForeverFishing is touched", function()
    boot()
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    ahCut(true)
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 3800, "5%")
    W.ns.CallerModules.Set("ForeverFishing", "ahCut15", true)
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 3400, "15%")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "nobody else")
    ahCut(false)
    eq(v1().GetAuctionPriceByItemID("ForeverFishing", 100), 4000, "cut off: 15% alone does nothing")
end)

local function bar()
    local j = _G.ForeverFishing.bar
    j.GetLeft = function() return 100 end
    j.GetTop = function() return 500 end
    return j
end

test("badge: appears on the ForeverFishing bar, cycles Off, 5%, 15%, drags, hides on right-click", function()
    local ns = boot({ ff = true })
    local badge = ns.FFBadge
    eq(badge.Frame(), nil, "no bar yet: nothing built")
    _G.ForeverFishing:InitializeUI()
    local f = badge.Frame()
    check(f and f.shown, "built and shown on the bar")
    eq(f.strata, "FULLSCREEN", "in the bar's strata: a dialog strata would sit under it")
    eq(f.level, 180, "above the bar's own frames")
    eq(f.label.text, ns.L.FF_BADGE_OFF)
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_5)
    eq(ns.db.modules.ForeverFishing.ahCut, true)
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_15)
    eq(ns.db.modules.ForeverFishing.ahCut15, true)
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_OFF)
    eq(ns.db.modules.ForeverFishing.ahCut15, false)
    eq(ns.db.modules.ForeverFishing.ahCut, false)
    -- a drag saves the offset from the bar's corner, and the click that ends a drag does nothing
    bar()
    f.GetLeft, f.GetTop = function() return 130 end, function() return 520 end
    f.scripts.OnDragStart(f)
    f.scripts.OnDragStop(f)
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_OFF, "the end of a drag is not a click")
    -- a drag the game sends no click for must not swallow the next real click
    f.scripts.OnMouseDown(f)
    f.scripts.OnDragStart(f)
    f.scripts.OnDragStop(f)
    f.scripts.OnMouseDown(f)
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_5, "the next click works")
    f.scripts.OnClick(f, "LeftButton")
    f.scripts.OnClick(f, "LeftButton")
    eq(f.label.text, ns.L.FF_BADGE_OFF)
    eq(ns.db.overlays.ForeverFishing.x, 30)
    eq(ns.db.overlays.ForeverFishing.y, 20)
    -- right-click hides it and the setting says so
    f.scripts.OnClick(f, "RightButton")
    eq(ns.db.modules.ForeverFishing.ahBadge, false)
    check(not f.shown, "hidden")
    -- the settings switch and the command bring it back, and the command resets the place
    ns.CallerModules.Set("ForeverFishing", "ahBadge", true)
    check(f.shown, "back")
    ns.FFBadge.ResetPosition()
    eq(ns.db.overlays.ForeverFishing.x, nil)
    -- the master switch hides it
    ns.db.enabled = false
    ns.CallerModules.RefreshDisplays()
    check(not f.shown, "Pactolus off: hidden")
end)

test("badge: finds a bar that already exists, or one built after login", function()
    local ns = boot({ ff = "built" })
    check(ns.FFBadge.Frame(), "bar built before Pactolus looked: attached at once")
    -- Forever Fishing builds its bar after our login: the start-up hook, or the one look a few seconds later
    ns = boot({ ff = true })
    eq(ns.FFBadge.Frame(), nil)
    _G.ForeverFishingBar = newFrame("Frame") -- built without going through the hooked function
    runTimers()
    check(ns.FFBadge.Frame(), "found by name on the late look")
    eq(#W.errors, 0)
end)

test("badge: without Forever Fishing nothing is built, and saved positions are repaired", function()
    local ns = boot()
    eq(ns.FFBadge.Frame(), nil)
    ns = boot({ db = { overlays = { ForeverFishing = { x = "far", y = 12 }, [5] = {}, Other = "x" } } })
    eq(ns.db.overlays.ForeverFishing.x, nil, "junk dropped")
    eq(ns.db.overlays.ForeverFishing.y, 12, "good kept")
    eq(ns.db.overlays[5], nil)
    eq(ns.db.overlays.Other, nil)
end)

test("caller module: toggling tells that caller to refresh, even on pass-through", function()
    boot()
    local ff, mc = 0, 0
    v1().RegisterForDBUpdate("ForeverFishing", function() ff = ff + 1 end)
    v1().RegisterForDBUpdate("Mastercraft", function() mc = mc + 1 end)
    W.ns.SetCaller("ForeverFishing", "mode", "auctionator")
    runTimers()
    ff, mc = 0, 0
    ahCut(true)
    runTimers()
    eq(ff, 1, "told")
    eq(mc, 0, "nobody else")
    ahCut(true)
    runTimers()
    eq(ff, 1, "no change, no callback")
    W.ns.SetCaller("ForeverFishing", "mode", "midas")
    W.ns.SetCaller("ForeverFishing", "mode", "auctionator")
    runTimers()
    eq(ff, 2, "a changed source refreshes the caller that moved")
end)

test("caller module: saved settings are upgraded, repaired and reset", function()
    local ns = boot({ db = { schema = 1, callers = { ForeverFishing = { mode = "auctionator", metric = "fair", seen = 5 } } } })
    eq(ns.db.schema, 2)
    eq(ns.db.callers.ForeverFishing.mode, "auctionator", "old choices kept")
    eq(ns.db.callers.ForeverFishing.metric, "fair")
    eq(ns.db.callers.ForeverFishing.seen, 5)
    eq(ns.db.modules.ForeverFishing.ahCut, false)
    ns = boot({ db = { modules = { ForeverFishing = { ahCut = "yes" }, Later = { x = 1 } } } })
    eq(ns.db.modules.ForeverFishing.ahCut, false, "junk repaired")
    eq(ns.db.modules.Later.x, 1, "an unknown module's settings are kept")
    ns = boot({ db = { modules = "junk" } })
    eq(ns.db.modules.ForeverFishing.ahCut, false)
    ns = boot({ db = { modules = { ForeverFishing = { ahCut = true } } } })
    local bound = ns.db.modules.ForeverFishing
    eq(bound.ahCut, true, "a saved true is kept")
    ns.ResetCallers()
    eq(ns.db.modules.ForeverFishing, bound, "same table: the settings control stays bound")
    eq(bound.ahCut, false, "reset")
end)

test("caller module: its settings page, status line and item decision", function()
    local ns = boot({ settings = true })
    eq(#W.settingsLog.subcategories, 1)
    eq(W.settingsLog.subcategories[1].name, "ForeverFishing")
    W.mData.current[100], W.mData.lastSeen[100] = 4000, W.now
    v1().GetAuctionPriceByItemID("ForeverFishing", 100)
    local setting
    for _, s in ipairs(W.settingsLog.settings) do if s.key == "ahCut" then setting = s end end
    local calls = 0
    v1().RegisterForDBUpdate("ForeverFishing", function() calls = calls + 1 end)
    runTimers()
    calls = 0
    ns.db.modules.ForeverFishing.ahCut = true -- as the Settings system does, before the callback
    setting.cb(setting, true)
    runTimers()
    eq(calls, 1)
    W.printed = {}
    ns.HandleSlash("status")
    ns.HandleSlash("item 100")
    local out = table.concat(W.printed, "\n")
    check(out:find("ForeverFishing: midas, current, " .. ns.L.FF_AHCUT_SHORT, 1, true), "status: " .. out)
    check(out:find("38s 00c", 1, true), "item shows the net price: " .. out)
end)

test("callers: known addons are listed when installed, others when they ask", function()
    local ns = boot()
    local loaded = { ForeverFishing = true }
    _G.C_AddOns = { IsAddOnLoaded = function(name) return loaded[name] or false end }
    local function ids()
        local out = {}
        for _, c in ipairs(ns.CallerList()) do out[#out + 1] = c.id end
        return table.concat(out, ",")
    end
    eq(ids(), "ForeverFishing", "only what is installed")
    v1().GetAuctionPriceByItemID("ForeverFishing", 1)
    eq(ids(), "ForeverFishing", "listed once after it asks")
    v1().GetAuctionPriceByItemID("SomeAddon", 1)
    v1().GetAuctionAgeByItemID("Jettison", 1)
    eq(ids(), "ForeverFishing,Jettison,SomeAddon", "and whoever asks")
    eq(ns.CallerLabel("Jettison"), "Jettison (reads Midas)")
    _G.C_AddOns = nil
    check(ids():find("Mastercraft", 1, true), "without the API every known addon is listed")
    check(not ids():find("ItemTree", 1, true), "addons that read Midas themselves are not listed until they ask")
end)

test("callers: the addon that made a call is recorded once and shown when its name differs", function()
    local ns = boot()
    local reads = 0
    _G.debugstack = function()
        reads = reads + 1
        return '[string "@Interface/AddOns/Pactolus/Core.lua"]:1: in function <x>\n'
            .. '[string "@Interface/AddOns/CraftHelper/Prices.lua"]:9: in function <y>\n'
    end
    v1().GetAuctionPriceByItemID("CH", 1)
    v1().GetAuctionPriceByItemID("CH", 2)
    eq(ns.db.callers.CH.addon, "CraftHelper", "Pactolus' own frames are skipped")
    eq(reads, 1, "looked up once, not per price")
    eq(ns.CallerLabel("CH"), "CH (CraftHelper)")
    _G.debugstack = function() return "...ceAddOns/Mastercraft/Prices.lua:311: in function <z>\n" end
    v1().GetAuctionPriceByItemID("Mastercraft", 1)
    eq(ns.CallerLabel("Mastercraft"), "Mastercraft", "same name: nothing added")
    W.printed = {}
    ns.HandleSlash("status")
    check(table.concat(W.printed, "\n"):find("CH (CraftHelper): midas", 1, true), "status names the addon")
    -- nothing to read, or no debugstack at all: the caller is still recorded, and not asked again this session
    reads = 0
    _G.debugstack = function() reads = reads + 1 return "[C]: in ?" end
    v1().GetAuctionPriceByItemID("Loose", 1)
    v1().GetAuctionPriceByItemID("Loose", 2)
    eq(ns.db.callers.Loose.addon, nil)
    eq(reads, 1)
    _G.debugstack = nil
    v1().GetAuctionPriceByItemID("NoStack", 1)
    check(ns.db.callers.NoStack, "recorded")
    eq(#W.errors, 0)
    ns = boot({ db = { callers = { a = { addon = 5 } } } })
    eq(ns.db.callers.a.addon, nil, "junk repaired")
end)

test("callers page: a caller detected while the page is open appears without reopening it", function()
    local ns = boot({ settings = true })
    local f = W.settingsLog.canvas
    f.scripts.OnShow(f)
    local function pageText()
        for _, fr in ipairs(W.frames) do
            if fr.template == "UIPanelButtonTemplate" and fr.text == ns.L.NEXT then return fr.enabled end
        end
    end
    eq(pageText(), false, "one page of known addons")
    runTimers()
    for i = 1, 8 do v1().GetAuctionPriceByItemID("New" .. i, 1) end
    eq(runTimers(), 1, "one deferred refresh for many new callers")
    eq(pageText(), true, "a second page now")
end)

-- count the calls Pactolus makes into Midas and Auctionator
local function countCalls()
    local n = setmetatable({}, { __index = function() return 0 end })
    local function wrap(tbl, name)
        local f = tbl[name]
        if not f then return end
        tbl[name] = function(...) n[name] = n[name] + 1 return f(...) end
    end
    for _, name in ipairs({ "GetLivePrice", "GetIntraday", "GetMarketInfo", "GetFairPrice", "GetCurrentPrice" }) do
        wrap(_G.MidasAPI, name)
    end
    for _, name in ipairs({ "GetAuctionPriceByItemID", "GetAuctionAgeByItemID" }) do wrap(W.ns.orig, name) end
    return n
end

test("lighter lookups: a fresh item's price is answered without Auctionator or the exact age", function()
    boot()
    W.mData.current[100], W.mData.fair[100], W.mData.lastSeen[100] = 4000, 4500, W.now - 3600
    W.aData.prices[100], W.aData.ages[100] = 3900, 0
    local n = countCalls()
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000)
    eq(n.GetAuctionPriceByItemID, 0, "Auctionator not asked")
    eq(n.GetLivePrice, 0, "no live price read for the age")
    eq(n.GetIntraday, 0)
    -- stale by the coarse count: the old way of deciding still applies
    W.mData.lastSeen[100] = W.now - 10 * DAY
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 3900, "stale Midas yields to fresher Auctionator")
    check(n.GetAuctionPriceByItemID > 0, "Auctionator asked once Midas is stale")
    -- a live reading refines a stale coarse age
    W.mData.live[100] = { low = 4100, time = W.now - 60, current = true }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "a fresh live price makes Midas fresh: Midas keeps the answer")
end)

test("lighter lookups: age and exactness lookups skip the price guards; exactness stops at a Midas price", function()
    boot()
    W.mData.current[100], W.mData.fair[100], W.mData.lastSeen[100] = 4000, 4500, W.now - 2 * DAY
    W.aData.prices[100], W.aData.ages[100] = 3900, 0
    local n = countCalls()
    eq(v1().GetAuctionAgeByItemID("Mastercraft", 100), 2)
    eq(n.GetFairPrice, 0, "the guard's fair price is not read for an age")
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 100), true)
    eq(n.GetFairPrice, 0)
    local asked = n.GetAuctionPriceByItemID
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 100), true)
    eq(n.GetAuctionPriceByItemID, asked, "exactness: Midas has a price, nobody else is asked")
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 555), false, "nobody has a price")
    W.aData.prices[555] = 10
    eq(v1().IsAuctionDataExactByItemID("Mastercraft", 555), true, "only Auctionator has one")
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 4000, "the price lookup still guards")
    eq(n.GetFairPrice, 1)
end)

test("misses scan: asks Midas to quick-scan the missed items and says why when it cannot", function()
    boot()
    local asked
    local reply = { true }
    _G.MidasAPI.RequestScan = function(kind, ids) asked = { kind = kind, ids = ids } return reply[1], reply[2] end
    local function say(arg)
        W.printed = {}
        W.ns.HandleSlash("misses " .. arg)
        return table.concat(W.printed, "\n")
    end
    check(say("scan"):find(W.ns.L.MISSES_SCAN_EMPTY, 1, true), "no misses: nothing to scan")
    eq(asked, nil, "nothing asked")
    v1().GetAuctionPriceByItemID("Mastercraft", 700)
    v1().GetAuctionPriceByItemID("Mastercraft", 701)
    v1().GetAuctionPriceByItemID("Mastercraft", 700)
    check(say("scan"):find(string.format(W.ns.L.MISSES_SCAN_STARTED, 2), 1, true), "started, with the count")
    eq(asked.kind, "quick")
    table.sort(asked.ids)
    eq(table.concat(asked.ids, ","), "700,701", "each item once")
    reply = { false, "closed" }
    check(say("scan"):find(W.ns.L.MISSES_SCAN_closed, 1, true), "auction house closed")
    reply = { false, "fresh" }
    check(say("scan"):find(W.ns.L.MISSES_SCAN_fresh, 1, true), "too soon")
    reply = { false, "odd" }
    check(say("scan"):find("odd", 1, true), "unknown reason is shown")
    _G.MidasAPI.RequestScan = function() error("boom") end
    check(say("scan"):find(W.ns.L.MISSES_SCAN_unsupported, 1, true), "a failing Midas call is reported, not raised")
    _G.MidasAPI.RequestScan = nil
    check(say("scan"):find(W.ns.L.MISSES_SCAN_NOMIDAS, 1, true), "a Midas without RequestScan")
    eq(#W.errors, 0)
end)

test("price metric: cheapest units average reads Midas' offer book, per caller or default", function()
    boot()
    W.mData.current[100], W.mData.fair[100], W.mData.lastSeen[100] = 1000, 1500, W.now
    W.mData.depth = { [100] = { ts = W.now - 3600, levels = {
        { price = 1000, qty = 1, cum = 1 }, { price = 1200, qty = 2, cum = 3 }, { price = 2000, qty = 10, cum = 13 } } } }
    _G.MidasAPI.GetDepth = function(i) return W.mData.depth[i] end
    eq(W.ns.DEFAULTS.depthUnits, 5)
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1000, "off until chosen")
    W.ns.SetCaller("Mastercraft", "metric", "depth")
    -- 1 x 1000 + 2 x 1200 + 2 x 2000 = 7400 over 5 units
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1480)
    W.ns.db.depthUnits = 2
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1100, "the first two units: (1000 + 1200) / 2")
    W.ns.db.depthUnits = 100
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), math.floor((1000 + 2400 + 20000) / 13), "fewer listed than asked: all of them")
    W.ns.db.depthUnits = 5
    W.mData.depth[100].ts = W.now - 4 * DAY
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1000, "an old book: current price")
    W.mData.depth[100] = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1000, "no book: current price")
    W.mData.depth[100] = { ts = W.now, levels = { { price = "x", qty = 1 } } }
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1000, "a damaged book: current price")
    _G.MidasAPI.GetDepth = nil
    eq(v1().GetAuctionPriceByItemID("Mastercraft", 100), 1000, "a Midas without depth: current price")
    eq(#W.errors, 0)
    local ns = boot({ db = { metric = "depth", depthUnits = 1000 } })
    eq(ns.db.metric, "depth", "a saved choice survives")
    eq(ns.db.depthUnits, ns.DEPTH_MAX, "clamped")
    ns = boot({ db = { depthUnits = "abc" } })
    eq(ns.db.depthUnits, ns.DEFAULTS.depthUnits)
end)

realPrint(string.format("\n%d passed, %d failed", passed, #failures))
if #failures > 0 then error(#failures .. " test(s) failed") end
