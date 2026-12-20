-- Pactolus: Forever Fishing. It values a catch at the full auction price (no auction house cut), so it gets an
-- optional cut, off by default: 5% at your faction's auction house, 15% at a neutral one. Addons that already take the
-- cut themselves must never get one here.
--
-- Which cut is yours to say: Pactolus cannot know where you will sell while you fish, so there is no detection. A badge
-- on Forever Fishing's journal shows the cut and changes it with a click (Off, 5%, 15%); the same choice is on this
-- addon's settings page.
local addonName, ns = ...

local KEEP_PERCENT = 95         -- what the seller keeps: your faction's auction house takes 5%
local KEEP_PERCENT_NEUTRAL = 85 -- a neutral auction house (Booty Bay, Gadgetzan, Everlook) takes 15%
local ID = "ForeverFishing"

local function saved()
    return ns.db and ns.db.modules and ns.db.modules[ID]
end

local badge

-- Off -> 5% -> 15% -> Off
local function cycle()
    local s = saved()
    if not s then return end
    if not s.ahCut then
        ns.CallerModules.Set(ID, "ahCut", true)
    elseif not s.ahCut15 then
        ns.CallerModules.Set(ID, "ahCut15", true)
    else
        ns.CallerModules.Set(ID, "ahCut15", false)
        ns.CallerModules.Set(ID, "ahCut", false)
    end
end

local function cutText()
    local s = saved() or {}
    if not s.ahCut then return ns.L.FF_BADGE_OFF end
    return s.ahCut15 and ns.L.FF_BADGE_15 or ns.L.FF_BADGE_5
end

ns.CallerModules.Register({
    id = ID,
    options = {
        { key = "ahCut", default = false, label = "OPT_FF_AHCUT", tooltip = "OPT_FF_AHCUT_TIP", short = "FF_AHCUT_SHORT" },
        { key = "ahCut15", default = false, label = "OPT_FF_AHCUT15", tooltip = "OPT_FF_AHCUT15_TIP", short = "FF_AHCUT15_SHORT" },
        { key = "ahBadge", default = true, label = "OPT_FF_BADGE", tooltip = "OPT_FF_BADGE_TIP" },
    },
    adjustPrice = function(price, settings)
        if not settings.ahCut then return price end
        return math.floor(price * (settings.ahCut15 and KEEP_PERCENT_NEUTRAL or KEEP_PERCENT) / 100)
    end,
    onChange = function() if badge then badge.Refresh() end end,
})

badge = ns.Overlay.New({
    id = ID,
    text = cutText,
    tip = { "FF_BADGE_TIP_TITLE", "FF_BADGE_TIP_BODY" },
    click = cycle,
    dismiss = function() ns.CallerModules.Set(ID, "ahBadge", false) end,
    enabled = function() local s = saved(); return s ~= nil and s.ahBadge == true end,
})
ns.FFBadge = badge

-- Forever Fishing builds its journal when it is first opened, so look for it after each opening (a post-hook on its
-- own methods: nothing of theirs is replaced or called)
local hooked = false
local function attach()
    badge.Attach(_G.ForeverFishingJournal)
end

local function hook()
    if hooked then return end
    local FF = _G.ForeverFishing
    if type(FF) ~= "table" or not _G.hooksecurefunc then return end
    hooked = true
    for _, method in ipairs({ "ShowJournal", "ShowCompactMasterChef" }) do
        if type(FF[method]) == "function" then _G.hooksecurefunc(FF, method, attach) end
    end
    attach() -- already open when Pactolus got here
end

hook()
ns.On("ADDON_LOADED", function(name) if name == ID then hook() end end)
ns.On("PLAYER_LOGIN", hook)
