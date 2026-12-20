-- Pactolus: caller modules. A module describes one addon that asks for prices (by its callerID) and, when that addon
-- needs something of its own, the settings and the price rule that apply to it and to nobody else. Every other caller,
-- including ones seen for the first time, is the default: the source and price chosen in the settings, no extra rule.
--
-- To add an addon, make a file in this folder, list it in Pactolus.toc after Registry.lua and call:
--   ns.CallerModules.Register({
--       id = "CallerID",          -- the callerID the addon passes to Auctionator
--       addon = "FolderName",     -- its addon folder when that differs from the id
--       nativeMidas = true,       -- it reads Midas itself: listed only once it actually asks
--       options = { { key = "x", default = false, label = "LOCALE_KEY", tooltip = "LOCALE_KEY", short = "LOCALE_KEY" } },
--       adjustPrice = function(price, settings) return price end, -- only called for this caller's price answers
--   })
-- Options are booleans, saved in PactolusDB.modules[id][key].
local addonName, ns = ...

local M = { list = {}, byID = {} }
ns.CallerModules = M

function M.Register(def)
    assert(type(def) == "table" and type(def.id) == "string" and not M.byID[def.id], "bad or duplicate caller module")
    M.byID[def.id] = def
    M.list[#M.list + 1] = def
end

-- whether the module's addon is loaded; true when the client cannot say, so that nothing is hidden by mistake
function M.IsPresent(def)
    local C = _G.C_AddOns
    if not (C and C.IsAddOnLoaded) then return true end
    local ok, loaded = pcall(C.IsAddOnLoaded, def.addon or def.id)
    if not ok then return true end
    return loaded and true or false
end

-- defaults and repair, from ns.InitDB. Saved settings of a module that is not here are left alone.
function M.InitSettings(db)
    if type(db.modules) ~= "table" then db.modules = {} end
    for _, def in ipairs(M.list) do
        if def.options then
            local saved = db.modules[def.id]
            if type(saved) ~= "table" then
                saved = {}
                db.modules[def.id] = saved
            end
            for _, option in ipairs(def.options) do
                if type(saved[option.key]) ~= type(option.default) then saved[option.key] = option.default end
            end
        end
    end
end

-- user-driven change of one module setting; the caller is told to ask for its prices again
function M.Set(id, key, value)
    local saved = ns.db and ns.db.modules[id]
    if not saved or type(saved[key]) ~= type(value) or saved[key] == value then return end
    saved[key] = value
    M.Changed(id)
end

-- a setting of the module changed (from Set or the settings page): tell the caller, and the module's own display
function M.Changed(id)
    ns.NotifyListeners("CALLER", id)
    local def = M.byID[id]
    if def and def.onChange then def.onChange() end
end

-- the modules' own displays, after something outside their settings changed (the master switch)
function M.RefreshDisplays()
    for _, def in ipairs(M.list) do
        if def.onChange then def.onChange() end
    end
end

-- back to defaults, in place: the settings controls are bound to these tables
function M.Reset()
    if not ns.db then return end
    for _, def in ipairs(M.list) do
        for _, option in ipairs(def.options or {}) do M.Set(def.id, option.key, option.default) end
    end
end

-- the module whose price rule is in force for this callerID, or nil
local function ruled(callerID)
    if not ns.db or not ns.db.enabled or type(callerID) ~= "string" then return nil end
    if issecretvalue and issecretvalue(callerID) then return nil end
    local def = M.byID[callerID]
    if def and def.adjustPrice then return def end
    return nil
end

function M.HasPriceRule(callerID)
    return ruled(callerID) ~= nil
end

-- a price on its way to callerID, from whichever source, after that caller's own rule
function M.AdjustPrice(callerID, price)
    local def = ruled(callerID)
    if not def or type(price) ~= "number" then return price end
    return def.adjustPrice(price, ns.db.modules[def.id] or {})
end

-- the short names of the module settings that are switched on, for /pactolus status
function M.ActiveText(id)
    local def, saved = M.byID[id], ns.db and ns.db.modules[id]
    local on = {}
    for _, option in ipairs(def and def.options or {}) do
        if option.short and saved and saved[option.key] == true then on[#on + 1] = ns.L[option.short] end
    end
    return table.concat(on, ", ")
end
