-- Pactolus: Options. Settings > AddOns > Pactolus (global choices, native controls) and
-- Pactolus > Callers (per-addon source and price, a canvas page).
local addonName, ns = ...
local L = ns.L

local category, callersCategory
local registered = false

local ROWS = 10
local ROW_H = 28

---------------------------------------------------------------------------
-- Labels
---------------------------------------------------------------------------
local function modeLabel(mode)
    if mode == "auctionator" then return L.MODE_AUCTIONATOR end
    return L.MODE_MIDAS
end

local function metricLabel(metric)
    if metric == "fair" then return L.METRIC_FAIR end
    if metric == "live" then return L.METRIC_LIVE end
    if metric == "quick" then return L.METRIC_QUICK end
    if metric == "depth" then return L.METRIC_DEPTH end
    return L.METRIC_CURRENT
end

-- next value in a cycle; a nil result means "default"
local function cycle(list, current)
    local at = 1
    for i, v in ipairs(list) do
        if v == (current or false) then at = i break end
    end
    local nextValue = list[at % #list + 1]
    if nextValue == false then return nil end
    return nextValue
end
local MODE_CYCLE = { false, "midas", "auctionator" }
local METRIC_CYCLE = { false, "current", "fair", "live", "quick", "depth" }

---------------------------------------------------------------------------
-- Callers page
---------------------------------------------------------------------------
local page = 1
local callersFrame
local rows = {}
local pageText, prevButton, nextButton, resetButton

local function setEnabled(button, enabled)
    if enabled then button:Enable() else button:Disable() end
end

local function refreshCallers()
    if not callersFrame or not ns.db then return end
    local list = ns.CallerList()
    local pages = math.max(1, math.ceil(#list / ROWS))
    if page > pages then page = pages end
    if page < 1 then page = 1 end

    for i = 1, ROWS do
        local row = rows[i]
        local item = list[(page - 1) * ROWS + i]
        if item then
            local entry = ns.db.callers[item.id]
            row.id = item.id
            local label = ns.CallerLabel(item.id)
            row.name:SetText(item.seen and label or (label .. "  " .. L.NOT_SEEN))
            row.name:SetFontObject(item.seen and "GameFontHighlight" or "GameFontDisable")
            local midasOnly = not ns.HasRealAuctionator()
            row.midasOnly = midasOnly
            setEnabled(row.source, not midasOnly)
            if midasOnly then
                row.source:SetText(L.MODE_MIDAS_ONLY)
            elseif entry and entry.mode then
                row.source:SetText(modeLabel(entry.mode))
            else
                row.source:SetText(string.format(L.DEFAULT_FMT, modeLabel(ns.db.defaultMode)))
            end
            if entry and entry.metric then
                row.metric:SetText(metricLabel(entry.metric))
            else
                row.metric:SetText(string.format(L.DEFAULT_FMT, metricLabel(ns.db.metric)))
            end
            local st = ns.session[item.id]
            if st and st.asked > 0 then
                row.stats:SetText(string.format(L.STATS_FMT, st.asked, st.midas, st.fallback, st.pass))
            else
                row.stats:SetText("")
            end
            row.frame:Show()
        else
            row.id = nil
            row.frame:Hide()
        end
    end

    pageText:SetText(string.format(L.PAGE_FMT, page, pages))
    setEnabled(prevButton, page > 1)
    setEnabled(nextButton, page < pages)
end

-- A new caller while the page is open: redraw once, after the price lookup that revealed it has returned
local redrawPending = false
function ns.CallersChanged()
    if redrawPending or not callersFrame or not callersFrame:IsVisible() then return end
    if not (_G.C_Timer and _G.C_Timer.After) then return end
    redrawPending = true
    _G.C_Timer.After(0, function()
        redrawPending = false
        refreshCallers()
    end)
end

-- bodyText: a string, or a function returning one (read each time the tooltip opens)
local function attachTooltip(button, titleText, bodyText)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(titleText)
        GameTooltip:AddLine(type(bodyText) == "function" and bodyText() or bodyText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function buildCallersFrame()
    local f = CreateFrame("Frame")
    callersFrame = f

    local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.CALLERS_TITLE)

    local help = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    help:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    help:SetWidth(560)
    help:SetJustifyH("LEFT")
    help:SetText(L.CALLERS_HELP)

    local top = -110
    local colName = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    colName:SetPoint("TOPLEFT", 16, top)
    colName:SetText(L.COL_ADDON)
    local colSource = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    colSource:SetPoint("TOPLEFT", 196, top)
    colSource:SetText(L.COL_SOURCE)
    local colPrice = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    colPrice:SetPoint("TOPLEFT", 386, top)
    colPrice:SetText(L.COL_PRICE)

    for i = 1, ROWS do
        local y = top - 20 - (i - 1) * ROW_H
        local row = {}
        row.frame = CreateFrame("Frame", nil, f)
        row.frame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, y)
        row.frame:SetSize(700, ROW_H)

        row.name = row.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.name:SetPoint("LEFT", row.frame, "LEFT", 16, 0)
        row.name:SetWidth(170)
        row.name:SetJustifyH("LEFT")

        row.source = CreateFrame("Button", nil, row.frame, "UIPanelButtonTemplate")
        row.source:SetSize(180, 22)
        row.source:SetPoint("LEFT", row.frame, "LEFT", 192, 0)
        row.source:SetScript("OnClick", function()
            if not row.id or row.midasOnly then return end
            local entry = ns.db.callers[row.id]
            ns.SetCaller(row.id, "mode", cycle(MODE_CYCLE, entry and entry.mode))
            refreshCallers()
        end)
        attachTooltip(row.source, L.TIP_SOURCE_TITLE, function()
            return row.midasOnly and L.TIP_SOURCE_NO_AUCTIONATOR or L.TIP_SOURCE_BODY
        end)

        row.metric = CreateFrame("Button", nil, row.frame, "UIPanelButtonTemplate")
        row.metric:SetSize(150, 22)
        row.metric:SetPoint("LEFT", row.source, "RIGHT", 6, 0)
        row.metric:SetScript("OnClick", function()
            if not row.id then return end
            local entry = ns.db.callers[row.id]
            ns.SetCaller(row.id, "metric", cycle(METRIC_CYCLE, entry and entry.metric))
            refreshCallers()
        end)
        attachTooltip(row.metric, L.TIP_PRICE_TITLE, L.TIP_PRICE_BODY)

        row.stats = row.frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        row.stats:SetPoint("LEFT", row.metric, "RIGHT", 10, 0)
        row.stats:SetJustifyH("LEFT")

        rows[i] = row
    end

    local bottom = top - 20 - ROWS * ROW_H - 10

    prevButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    prevButton:SetSize(80, 22)
    prevButton:SetPoint("TOPLEFT", f, "TOPLEFT", 16, bottom)
    prevButton:SetText(L.PREV)
    prevButton:SetScript("OnClick", function() page = page - 1 refreshCallers() end)

    nextButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    nextButton:SetSize(80, 22)
    nextButton:SetPoint("LEFT", prevButton, "RIGHT", 6, 0)
    nextButton:SetText(L.NEXT)
    nextButton:SetScript("OnClick", function() page = page + 1 refreshCallers() end)

    pageText = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    pageText:SetPoint("LEFT", nextButton, "RIGHT", 12, 0)

    resetButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetButton:SetSize(190, 22)
    resetButton:SetPoint("TOPLEFT", f, "TOPLEFT", 386, bottom)
    resetButton:SetText(L.RESET_ALL)
    local armed = false
    resetButton:SetScript("OnClick", function(self)
        if not armed then
            armed = true
            self:SetText(L.RESET_CONFIRM)
            if _G.C_Timer and _G.C_Timer.After then
                _G.C_Timer.After(4, function()
                    armed = false
                    self:SetText(L.RESET_ALL)
                end)
            end
            return
        end
        armed = false
        self:SetText(L.RESET_ALL)
        ns.ResetCallers()
        refreshCallers()
    end)

    f:SetScript("OnShow", refreshCallers)
    f.OnRefresh = refreshCallers
    return f
end

---------------------------------------------------------------------------
-- Registration
---------------------------------------------------------------------------
local function onSettingChanged()
    ns.NotifyListeners()
end

local function addSetting(variable, key, valueType, name, default)
    local setting = Settings.RegisterAddOnSetting(category, "PACTOLUS_" .. variable, key, ns.db, valueType, name, default)
    if setting and setting.SetValueChangedCallback then
        setting:SetValueChangedCallback(onSettingChanged)
    end
    return setting
end

local function addDropdown(variable, key, name, tooltip, default, choices)
    local setting = addSetting(variable, key, Settings.VarType.String, name, default)
    local function options()
        local container = Settings.CreateControlTextContainer()
        for _, choice in ipairs(choices) do container:Add(choice[1], choice[2]) end
        return container:GetData()
    end
    Settings.CreateDropdown(category, setting, options, tooltip)
end

-- one native page per caller module that has settings of its own
local function buildModulePages()
    if not Settings.RegisterVerticalLayoutSubcategory then return end
    for _, module in ipairs(ns.CallerModules.list) do
        if module.options then
            local sub = Settings.RegisterVerticalLayoutSubcategory(category, module.id)
            for _, option in ipairs(module.options) do
                local setting = Settings.RegisterAddOnSetting(sub, "PACTOLUS_" .. module.id .. "_" .. option.key,
                    option.key, ns.db.modules[module.id], Settings.VarType.Boolean, L[option.label], option.default)
                if setting and setting.SetValueChangedCallback then
                    setting:SetValueChangedCallback(function() ns.CallerModules.Changed(module.id) end)
                end
                Settings.CreateCheckbox(sub, setting, L[option.tooltip])
            end
        end
    end
end

local started = false

function ns.BuildOptions()
    if registered or started or not ns.db then return end
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting
        and Settings.CreateCheckbox and Settings.CreateDropdown and Settings.CreateControlTextContainer
        and Settings.RegisterAddOnCategory) then
        return
    end
    -- once registration has begun it is never retried: a half-built category must not be registered twice
    started = true
    local D = ns.DEFAULTS

    category = Settings.RegisterVerticalLayoutCategory(L.ADDON_TITLE)

    local enabled = addSetting("ENABLED", "enabled", Settings.VarType.Boolean, L.OPT_ENABLED, D.enabled)
    Settings.CreateCheckbox(category, enabled, L.OPT_ENABLED_TIP)

    addDropdown("DEFAULT_MODE", "defaultMode", L.OPT_DEFAULT_MODE, L.OPT_DEFAULT_MODE_TIP, D.defaultMode, {
        { "midas", L.MODE_MIDAS },
        { "auctionator", L.MODE_AUCTIONATOR },
    })

    addDropdown("METRIC", "metric", L.OPT_METRIC, L.OPT_METRIC_TIP, D.metric, {
        { "current", L.METRIC_CURRENT },
        { "fair", L.METRIC_FAIR },
        { "live", L.METRIC_LIVE },
        { "quick", L.METRIC_QUICK },
        { "depth", L.METRIC_DEPTH },
    })

    addDropdown("POLICY", "policy", L.OPT_POLICY, L.OPT_POLICY_TIP, D.policy, {
        { "midasFirst", L.POLICY_MIDAS_FIRST },
        { "unlessStale", L.POLICY_UNLESS_STALE },
        { "freshest", L.POLICY_FRESHEST },
    })

    if Settings.CreateSlider and Settings.CreateSliderOptions then
        local stale = addSetting("STALE_DAYS", "staleDays", Settings.VarType.Number, L.OPT_STALE_DAYS, D.staleDays)
        local sliderOptions = Settings.CreateSliderOptions(ns.STALE_MIN, ns.STALE_MAX, 1)
        local mixin = _G.MinimalSliderWithSteppersMixin
        if sliderOptions.SetLabelFormatter and mixin and mixin.Label then
            pcall(sliderOptions.SetLabelFormatter, sliderOptions, mixin.Label.Right, function(value)
                return string.format(L.DAYS_FMT, value)
            end)
        end
        Settings.CreateSlider(category, stale, sliderOptions, L.OPT_STALE_DAYS_TIP)
    end

    local guard = addSetting("GUARD", "guard", Settings.VarType.Boolean, L.OPT_GUARD, D.guard)
    Settings.CreateCheckbox(category, guard, L.OPT_GUARD_TIP)

    if Settings.CreateSlider and Settings.CreateSliderOptions then
        local pct = addSetting("GUARD_BELOW", "guardBelow", Settings.VarType.Number, L.OPT_GUARD_BELOW, D.guardBelow)
        local pctOptions = Settings.CreateSliderOptions(ns.GUARD_MIN, ns.GUARD_MAX, 5)
        local mixin = _G.MinimalSliderWithSteppersMixin
        if pctOptions.SetLabelFormatter and mixin and mixin.Label then
            pcall(pctOptions.SetLabelFormatter, pctOptions, mixin.Label.Right, function(value)
                return string.format(L.BELOW_FMT, value)
            end)
        end
        Settings.CreateSlider(category, pct, pctOptions, L.OPT_GUARD_BELOW_TIP)
    end

    local high = addSetting("HIGH_GUARD", "highGuard", Settings.VarType.Boolean, L.OPT_HIGH_GUARD, D.highGuard)
    Settings.CreateCheckbox(category, high, L.OPT_HIGH_GUARD_TIP)

    if Settings.CreateSlider and Settings.CreateSliderOptions then
        local hpct = addSetting("HIGH_GUARD_ABOVE", "highGuardAbove", Settings.VarType.Number, L.OPT_HIGH_GUARD_ABOVE, D.highGuardAbove)
        local hOptions = Settings.CreateSliderOptions(ns.HIGH_GUARD_MIN, ns.HIGH_GUARD_MAX, 10)
        local mixin = _G.MinimalSliderWithSteppersMixin
        if hOptions.SetLabelFormatter and mixin and mixin.Label then
            pcall(hOptions.SetLabelFormatter, hOptions, mixin.Label.Right, function(value)
                return string.format(L.ABOVE_FMT, value)
            end)
        end
        Settings.CreateSlider(category, hpct, hOptions, L.OPT_HIGH_GUARD_ABOVE_TIP)
    end

    local variant = addSetting("VARIANT_FALLBACK", "variantFallback", Settings.VarType.Boolean, L.OPT_VARIANT, D.variantFallback)
    Settings.CreateCheckbox(category, variant, L.OPT_VARIANT_TIP)

    if Settings.CreateSlider and Settings.CreateSliderOptions then
        local vdays = addSetting("VARIANT_STALE_DAYS", "variantStaleDays", Settings.VarType.Number, L.OPT_VARIANT_DAYS, D.variantStaleDays)
        local vOptions = Settings.CreateSliderOptions(ns.STALE_MIN, ns.STALE_MAX, 1)
        local mixin = _G.MinimalSliderWithSteppersMixin
        if vOptions.SetLabelFormatter and mixin and mixin.Label then
            pcall(vOptions.SetLabelFormatter, vOptions, mixin.Label.Right, function(value)
                return string.format(L.DAYS_FMT, value)
            end)
        end
        Settings.CreateSlider(category, vdays, vOptions, L.OPT_VARIANT_DAYS_TIP)
    end

    if Settings.CreateSlider and Settings.CreateSliderOptions then
        local units = addSetting("DEPTH_UNITS", "depthUnits", Settings.VarType.Number, L.OPT_DEPTH_UNITS, D.depthUnits)
        Settings.CreateSlider(category, units, Settings.CreateSliderOptions(ns.DEPTH_MIN, ns.DEPTH_MAX, 1), L.OPT_DEPTH_UNITS_TIP)
    end

    local standalone = addSetting("STANDALONE", "standalone", Settings.VarType.Boolean, L.OPT_STANDALONE, D.standalone)
    Settings.CreateCheckbox(category, standalone, L.OPT_STANDALONE_TIP)

    local welcome = addSetting("WELCOME", "welcome", Settings.VarType.Boolean, L.OPT_WELCOME, D.welcome)
    Settings.CreateCheckbox(category, welcome, L.OPT_WELCOME_TIP)

    if Settings.RegisterCanvasLayoutSubcategory then
        callersCategory = Settings.RegisterCanvasLayoutSubcategory(category, buildCallersFrame(), L.CALLERS_TITLE)
    end

    buildModulePages()

    Settings.RegisterAddOnCategory(category)
    registered = true
end

function ns.OptionsAvailable() return registered end

-- sub: open the Callers page instead of the root page
function ns.OpenOptions(sub)
    if InCombatLockdown and InCombatLockdown() then
        ns.Print(L.CANNOT_OPEN_IN_COMBAT)
        return
    end
    if not registered or not (Settings and Settings.OpenToCategory) then
        ns.Print(L.OPTIONS_UNAVAILABLE)
        return
    end
    local target = (sub and callersCategory) or category
    Settings.OpenToCategory(target:GetID())
end

ns.On("ADDON_LOADED", function(name)
    if name == addonName then ns.BuildOptions() end
end)
-- the Settings API can come up after our own ADDON_LOADED
ns.On("PLAYER_LOGIN", function() ns.BuildOptions() end)
