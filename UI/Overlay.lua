-- Pactolus: a small badge that sits on another addon's window. One job: show one short line, change one setting with a
-- click, move, and go away. It mirrors a native setting; the settings page stays the source of truth.
--
--   local badge = ns.Overlay.New({
--       id = "ForeverFishing",              -- saved position key
--       text = function() return "..." end, -- the line to show
--       tip = { "TITLE_KEY", "BODY_KEY" },  -- locale keys of the tooltip
--       click = function() end,             -- left click
--       dismiss = function() end,           -- right click: the owner switches the badge off in its settings
--       enabled = function() return true end, -- false hides it (the owner's setting)
--   })
--   badge.Attach(hostFrame)  -- the badge becomes a child of the host: it shows and hides with it, never touches it
--   badge.Refresh()
--
-- The badge is a plain child frame (not protected), so it works in combat and in the host's hidden-UI mode. Its position
-- is saved as an offset from the host's top left corner in PactolusDB.overlays[id].
local addonName, ns = ...

local O = {}
ns.Overlay = O

local WIDTH, HEIGHT = 96, 18
local DEFAULT_X, DEFAULT_Y = 90, 20 -- above the host's top edge, near its left

local function offsets(db, id)
    if type(db.overlays) ~= "table" then db.overlays = {} end
    local entry = db.overlays[id]
    if type(entry) ~= "table" then entry = {}; db.overlays[id] = entry end
    return entry
end

function O.New(def)
    local badge = { def = def }
    local frame, host

    local function place()
        if not (frame and host) then return end
        local saved = ns.db and offsets(ns.db, def.id) or {}
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", host, "TOPLEFT", saved.x or DEFAULT_X, saved.y or DEFAULT_Y)
    end

    function badge.Refresh()
        if not frame then return end
        local on = ns.db and ns.db.enabled and def.enabled() and true or false
        if on then
            frame.label:SetText(def.text())
            frame:Show()
        else
            frame:Hide()
        end
    end

    local function create()
        frame = CreateFrame("Button", nil, host, "BackdropTemplate")
        frame:SetSize(WIDTH, HEIGHT)
        -- The host may draw in a higher strata than a dialog (Forever Fishing's bar does), and a badge below its host's
        -- strata is covered by the host's own frames: take the host's strata and sit above its frames.
        local strata = host.GetFrameStrata and host:GetFrameStrata()
        local level = host.GetFrameLevel and host:GetFrameLevel()
        frame:SetFrameStrata(type(strata) == "string" and strata or "DIALOG")
        frame:SetFrameLevel((type(level) == "number" and level or 0) + 20)
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        frame:RegisterForDrag("LeftButton")
        if frame.SetBackdrop then
            frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            frame:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
            frame:SetBackdropBorderColor(0.6, 0.5, 0.2, 1)
        end
        frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        frame.label:SetPoint("CENTER")
        local dragged = false
        -- every press starts clean: when the game sends no click after a drag, the flag must not outlive it

        -- every press starts clean: when the game sends no click after a drag, the flag must not outlive it
        frame:SetScript("OnMouseDown", function() dragged = false end)
        frame:SetScript("OnDragStart", function(self)
            dragged = true
            self:StartMoving()
        end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local left, top, hostLeft, hostTop = self:GetLeft(), self:GetTop(), host:GetLeft(), host:GetTop()
            if left and top and hostLeft and hostTop and ns.db then
                local saved = offsets(ns.db, def.id)
                saved.x, saved.y = math.floor(left - hostLeft + 0.5), math.floor(top - hostTop + 0.5)
            end
            place()
        end)
        frame:SetScript("OnClick", function(_, button)
            if dragged then dragged = false return end
            if button == "RightButton" then def.dismiss() else def.click() end
        end)
        frame:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(ns.L[def.tip[1]])
            GameTooltip:AddLine(ns.L[def.tip[2]], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        place()
    end

    -- the host frame exists now (or is the same one again): put the badge on it
    function badge.Attach(frameToHost)
        if type(frameToHost) ~= "table" then return end
        if host ~= frameToHost then
            host = frameToHost
            frame = nil -- a new host is a new window
        end
        if not frame then create() end
        badge.Refresh()
    end

    -- back to the default place, on the host if there is one
    function badge.ResetPosition()
        if ns.db then local saved = offsets(ns.db, def.id); saved.x, saved.y = nil, nil end
        place()
    end

    function badge.Frame() return frame end
    return badge
end

-- repair of the saved positions, from ns.InitDB
function O.InitSettings(db)
    if type(db.overlays) ~= "table" then db.overlays = {} end
    for id, entry in pairs(db.overlays) do
        if type(id) ~= "string" or type(entry) ~= "table" then
            db.overlays[id] = nil
        else
            for _, key in ipairs({ "x", "y" }) do
                local v = entry[key]
                if v ~= nil and (type(v) ~= "number" or v ~= v or math.abs(v) > 10000) then entry[key] = nil end
            end
        end
    end
end
