-- Pactolus: slash commands (/pactolus) and diagnostics.
local addonName, ns = ...
local L = ns.L
local R = ns.Resolver

local function enabledText(on)
    return on and L.ON or L.OFF
end

local function printStatus()
    ns.Print(string.format(L.STATUS_VERSION, ns.version))

    local midas = R.Midas()
    local midasLoaded = type(rawget(_G, "MidasAPI")) == "table"
    local midasText
    if midas then midasText = L.STATUS_MIDAS_READY
    elseif midasLoaded then midasText = L.STATUS_MIDAS_NOT_READY
    else midasText = L.STATUS_MIDAS_MISSING end
    ns.Print(L.STATUS_MIDAS .. " " .. midasText .. (ns.IsMidasHooked() and "" or " (" .. L.STATUS_NO_EVENTS .. ")"))

    if midas then
        local scanned = R.LastScan()
        if scanned then
            local fmt = _G.date or (os and os.date)
            ns.Print(string.format(L.STATUS_LAST_SCAN, fmt and fmt("%Y-%m-%d %H:%M", scanned) or tostring(scanned)))
        else
            ns.Print(L.STATUS_NO_SCAN)
        end
    end

    if ns.standalone then ns.Print(L.STATUS_STANDALONE) end
    if ns.IsInstalled() then
        ns.Print(L.STATUS_AUCTIONATOR .. " " .. string.format(L.STATUS_WRAPPED, #ns.wrapped, table.concat(ns.wrapped, ", ")))
        if #ns.missing > 0 then
            ns.Print(L.STATUS_AUCTIONATOR .. " " .. string.format(L.STATUS_NOT_FOUND, table.concat(ns.missing, ", ")))
        end
        ns.Print(string.format(L.STATUS_LISTENERS, ns.listenerCount()))
    else
        ns.Print(L.STATUS_AUCTIONATOR .. " " .. L.STATUS_AUCTIONATOR_MISSING)
    end

    local db = ns.db
    if not db then return end
    ns.Print(string.format(L.STATUS_SETTINGS, enabledText(db.enabled), (db.defaultMode == "midas") and L.MODE_MIDAS or L.MODE_AUCTIONATOR,
        db.metric, db.policy, db.staleDays))

    local parts = {}
    for _, reason in ipairs(ns.REASONS) do
        local n = ns.reasonCounts[reason]
        if n and n > 0 then parts[#parts + 1] = string.format("%s %d", L["REASON_" .. reason], n) end
    end
    if #parts > 0 then ns.Print(string.format(L.STATUS_REASONS, table.concat(parts, ", "))) end

    ns.Print(string.format(L.STATUS_GUARD, enabledText(db.guard), db.guardBelow, ns.guardHits))
    ns.Print(string.format(L.STATUS_HIGH_GUARD, enabledText(db.highGuard), db.highGuardAbove,
        ns.reasonCounts.highguard or 0))
    ns.Print(string.format(L.STATUS_VARIANT, enabledText(db.variantFallback), db.variantStaleDays, ns.variantHits))

    local any = false
    for _, item in ipairs(ns.CallerList()) do
        local mode, metric, override = ns.CallerSettings(item.id)
        local st = ns.session[item.id]
        if item.seen or override or (st and st.asked > 0) then
            any = true
            local line = string.format("  %s: %s, %s", ns.CallerLabel(item.id), mode, metric)
            local extras = ns.CallerModules.ActiveText(item.id)
            if extras ~= "" then line = line .. ", " .. extras end
            if st and st.asked > 0 then
                line = line .. "  " .. string.format(L.STATS_FMT, st.asked, st.midas, st.fallback, st.pass)
            end
            ns.Print(line)
        end
    end
    if not any then ns.Print("  " .. L.STATUS_NO_CALLERS) end
end

local function parseItem(text)
    if not text or text == "" then return nil end
    local id = text:match("|Hitem:(%d+)") or text:match("^item:(%d+)") or text:match("^(%d+)$")
    local link = (text:match("|Hitem:") or text:match("^item:")) and text or nil
    return tonumber(id), link
end

local function printItem(text)
    local id, link = parseItem(text)
    if not id then
        ns.Print(L.ITEM_USAGE)
        return
    end
    ns.Print(string.format(L.ITEM_HEADER, id))

    -- a link may name a suffix variant ("of the Hierophant"): then Midas and Auctionator are asked for that variant
    local t = (link and R.ResolveLink(link)) or id
    local key = type(t) == "table" and t.key or id
    if type(t) == "table" and t.variant then ns.Print("  " .. string.format(L.ITEM_VARIANT, tostring(key))) end

    local ap, aage = R.AuctionatorPrice(t), R.AuctionatorAge(t)
    ns.Print("  Auctionator: " .. ns.Money(ap) .. ((aage ~= nil) and (" (" .. string.format(L.DAYS_FMT, aage) .. ")") or ""))

    local api = R.Midas()
    if not api then
        ns.Print("  Midas: " .. L.STATUS_MIDAS_NOT_READY)
        return
    end
    local page = {}
    for _, metric in ipairs({ "current", "fair", "live", "quick", "depth" }) do
        page[#page + 1] = metric .. " " .. ns.Money(R.MidasPrice(api, key, metric))
    end
    local mage = R.MidasAge(api, key)
    ns.Print("  Midas: " .. table.concat(page, ", ") .. ((mage ~= nil) and (" (" .. string.format(L.DAYS_FMT, mage) .. ")") or ""))

    -- a variant's price is its own; the cheapest of all suffixes is shown beside it for comparison
    if type(t) == "table" and t.variant then
        ns.Print("  " .. string.format(L.ITEM_BASE, ns.Money(R.AuctionatorPrice(id)), ns.Money(R.MidasPrice(api, id, "current"))))
    end

    for _, item in ipairs(ns.CallerList()) do
        if item.seen then
            local mode, metric = ns.CallerSettings(item.id)
            local text2
            if not ns.db.enabled or mode ~= "midas" then
                text2 = L.ITEM_PASSTHROUGH
            else
                local source, price, _, reason = R.Decide(t, metric, true)
                if source then
                    price = ns.CallerModules.AdjustPrice(item.id, price)
                    text2 = string.format("%s %s (%s)", source, ns.Money(price), L["REASON_" .. tostring(reason)])
                else
                    text2 = L.NONE
                end
            end
            local extras = ns.CallerModules.ActiveText(item.id)
            if extras ~= "" then text2 = text2 .. ", " .. extras end
            ns.Print("  -> " .. item.id .. ": " .. text2)
        end
    end
end

local MISSES_SHOWN = 15

local function missName(entry)
    local C = _G.C_Item
    local name
    if C and C.GetItemNameByID and entry.id then
        local ok, n = pcall(C.GetItemNameByID, entry.link or entry.id)
        if ok and type(n) == "string" and n ~= "" then name = n end
    end
    if name and tostring(entry.key) ~= tostring(entry.id) then return name .. " (" .. tostring(entry.key) .. ")" end
    return name or string.format(L.MISSES_ITEM_FALLBACK, tostring(entry.key))
end

local SCAN_MAX = 500 -- what Midas' RequestScan takes at most

-- Ask Midas for a quick scan of the items on the misses list. Midas does the scanning and decides when it may.
local function scanMisses()
    local api = R.Midas()
    if not (api and type(api.RequestScan) == "function") then
        ns.Print(L.MISSES_SCAN_NOMIDAS)
        return
    end
    local ids, seen = {}, {}
    for _, e in ipairs(ns.MissList()) do
        -- a suffix variant is scanned through its base item
        if type(e.id) == "number" and not seen[e.id] and #ids < SCAN_MAX then
            seen[e.id] = true
            ids[#ids + 1] = e.id
        end
    end
    if #ids == 0 then
        ns.Print(L.MISSES_SCAN_EMPTY)
        return
    end
    local ok, started, reason = pcall(api.RequestScan, "quick", ids)
    if ok and started then
        ns.Print(string.format(L.MISSES_SCAN_STARTED, #ids))
        return
    end
    if not ok then reason = "unsupported" end
    local text = reason == "empty" and L.MISSES_SCAN_EMPTY or rawget(L, "MISSES_SCAN_" .. tostring(reason))
    ns.Print(text or string.format(L.MISSES_SCAN_OTHER, tostring(reason)))
end

local function printMisses(arg)
    if arg == "scan" then
        scanMisses()
        return
    end
    if arg == "clear" then
        ns.ClearMisses()
        ns.Print(L.MISSES_CLEARED)
        return
    end
    local list = ns.MissList()
    if #list == 0 then
        ns.Print(L.MISSES_NONE)
        return
    end
    ns.Print(string.format(L.MISSES_HEADER, #list))
    for i = 1, math.min(#list, MISSES_SHOWN) do
        local e = list[i]
        local where = L.MISSES_NOBODY
        if e.auctionator then
            local variant = e.link ~= nil and tostring(e.key) ~= tostring(e.id)
            local price = R.AuctionatorPrice(variant and { id = e.id, key = e.key, link = e.link, variant = true } or e.id)
            where = string.format(L.MISSES_AUCTIONATOR, ns.Money(price))
        end
        ns.Print(string.format(L.MISSES_ROW, missName(e), e.n, where))
    end
    if #list > MISSES_SHOWN then ns.Print(string.format(L.MISSES_MORE, #list - MISSES_SHOWN)) end
    ns.Print(L.MISSES_HINT)
end

-- The login greeting: one friendly line about how Pactolus is doing, plus where to go from here.
-- force: show it even when the greeting is switched off (/pactolus welcome)
function ns.ShowWelcome(force)
    if not ns.db then return end
    if not force and not ns.db.welcome then return end
    local text
    local hasMidas = type(rawget(_G, "MidasAPI")) == "table"
    if not ns.db.enabled then
        text = L.WELCOME_OFF
    elseif not hasMidas and not ns.HasRealAuctionator() then
        text = L.WELCOME_NEITHER
    elseif not ns.IsInstalled() then
        text = L.WELCOME_NO_AUCTIONATOR
    elseif not hasMidas then
        text = L.WELCOME_NO_MIDAS
    elseif not R.Midas() then
        text = L.WELCOME_MIDAS_WARMING
    elseif ns.standalone then
        text = L.WELCOME_STANDALONE
    elseif not (ns.orig and ns.orig.RegisterForDBUpdate) then
        text = L.WELCOME_NO_UPDATES
    else
        text = L.WELCOME_OK
    end
    ns.Print(text)
    ns.Print(L.WELCOME_HINT)
end

-- shown a few seconds after a fresh login (not after /reload) so Midas has had time to become ready
ns.On("PLAYER_LOGIN", function(_, isReloadingUi)
    if isReloadingUi then return end
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(6, function() ns.ShowWelcome(false) end)
    else
        ns.ShowWelcome(false)
    end
end)

local function printHelp()
    ns.Print(L.HELP_TITLE)
    ns.Print("  /pactolus  " .. L.HELP_OPEN)
    ns.Print("  /pactolus callers  " .. L.HELP_CALLERS)
    ns.Print("  /pactolus status  " .. L.HELP_STATUS)
    ns.Print("  /pactolus item <id|link>  " .. L.HELP_ITEM)
    ns.Print("  /pactolus on | off  " .. L.HELP_ONOFF)
    ns.Print("  /pactolus misses  " .. L.HELP_MISSES)
    ns.Print("  /pactolus welcome  " .. L.HELP_WELCOME)
    ns.Print("  /pactolus badge  " .. L.HELP_BADGE)
end

local function handle(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local command, rest = msg:match("^(%S*)%s*(.-)$")
    command = (command or ""):lower()

    if command == "" or command == "options" or command == "config" then
        ns.OpenOptions(false)
    elseif command == "callers" then
        ns.OpenOptions(true)
    elseif command == "status" then
        printStatus()
    elseif command == "item" then
        printItem(rest)
    elseif command == "misses" then
        printMisses((rest or ""):lower())
    elseif command == "badge" then
        if ns.db then
            ns.FFBadge.ResetPosition()
            ns.CallerModules.Set("ForeverFishing", "ahBadge", true)
            ns.Print(L.BADGE_RESET)
        end
    elseif command == "welcome" then
        local arg = (rest or ""):lower()
        if (arg == "on" or arg == "off") and ns.db then
            ns.db.welcome = (arg == "on")
            ns.Print(string.format(L.WELCOME_NOW, enabledText(ns.db.welcome)))
        else
            ns.ShowWelcome(true)
        end
    elseif command == "on" or command == "off" then
        if ns.db then
            ns.db.enabled = (command == "on")
            ns.NotifyListeners()
            ns.CallerModules.RefreshDisplays()
            ns.Print(string.format(L.ENABLED_NOW, enabledText(ns.db.enabled)))
        end
    else
        printHelp()
    end
end

_G.SLASH_PACTOLUS1 = "/pactolus"
-- Never assign the SlashCmdList global itself (not even "x = x or {}"): any write to a Blizzard global from addon
-- code taints it, and Blizzard's chat parser reads it on every command, so protected commands such as /ginvite
-- would then be blocked. Adding a key to the existing table is the supported way.
if type(_G.SlashCmdList) == "table" then
    _G.SlashCmdList["PACTOLUS"] = handle
end
ns.HandleSlash = handle
