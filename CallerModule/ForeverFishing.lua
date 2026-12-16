-- Pactolus: Forever Fishing. It values a catch at the full auction price (no auction house cut), so it gets an
-- optional cut, off by default. Addons that already take the cut themselves must never get one here.
local addonName, ns = ...

local KEEP_PERCENT = 95 -- what the seller keeps: the faction auction house takes 5%

ns.CallerModules.Register({
    id = "ForeverFishing",
    options = {
        { key = "ahCut", default = false, label = "OPT_FF_AHCUT", tooltip = "OPT_FF_AHCUT_TIP", short = "FF_AHCUT_SHORT" },
    },
    adjustPrice = function(price, settings)
        if not settings.ahCut then return price end
        return math.floor(price * KEEP_PERCENT / 100)
    end,
})
