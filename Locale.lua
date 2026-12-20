-- Pactolus: localization. Every addon-owned string lives here.
-- ns.L returns the English text, or the key itself when a key is missing (never nil).
-- Other locales: add a file that calls ns.RegisterLocale("deDE", { KEY = "text", ... }) after this one
-- (list it in the TOC). Internal ids (saved keys, caller ids, slash words) are not localized.
local addonName, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

function ns.RegisterLocale(locale, strings)
    if type(strings) ~= "table" then return end
    if type(GetLocale) == "function" and GetLocale() ~= locale then return end
    for key, text in pairs(strings) do
        if type(text) == "string" then L[key] = text end
    end
end

-- enUS (complete base catalog)
L.ADDON_TITLE = "Pactolus"
L.NONE = "none"
L.ON = "on"
L.OFF = "off"
L.DAYS_FMT = "%d d"

-- options: root page
L.OPT_ENABLED = "Use Midas prices for other addons"
L.OPT_ENABLED_TIP = "When off, every addon gets Auctionator's own answers and Pactolus does nothing."
L.OPT_DEFAULT_MODE = "Default price source"
L.OPT_DEFAULT_MODE_TIP = "What an addon gets when you have not chosen for it on the Callers page. New addons that ask Auctionator for prices follow this setting. Without Auctionator installed, every addon gets Midas."
L.OPT_METRIC = "Default Midas price"
L.OPT_METRIC_TIP = "Current lowest is closest to what Auctionator reports. Fair market is Midas' estimate of a typical selling price. Live is the newest price the auction house showed. Quick sell is Midas' price for selling fast, a little under the current and fair prices. Cheapest units average is what buying a few units costs, not just the cheapest one."
L.OPT_POLICY = "When Midas is out of date"
L.OPT_POLICY_TIP = "Auctionator is always used when Midas has no price for an item. This chooses what happens when both have one."
L.OPT_STALE_DAYS = "Midas data is out of date after (days)"
L.OPT_STALE_DAYS_TIP = "Used by \"Midas unless out of date\". Auctionator replaces Midas only when Midas data is older than this and Auctionator's is newer."
L.OPT_GUARD = "Guard against freak low prices"
L.OPT_GUARD_TIP = "When the lowest Midas price is far below Midas' fair price (one mispriced listing, a 1c typo), addons get the fair price instead."
L.OPT_GUARD_BELOW = "Guard kicks in (% below fair)"
L.OPT_GUARD_BELOW_TIP = "A price more than this far below Midas' fair price is replaced by the fair price. Same percent as Midas' \"below fair\"."
L.OPT_HIGH_GUARD = "Guard against inflated prices"
L.OPT_HIGH_GUARD_TIP = "When the lowest Midas price is far above Midas' fair price (only an overpriced listing left), addons get the fair price instead. A real price rise is held back until Midas' fair price follows it."
L.OPT_HIGH_GUARD_ABOVE = "Upper guard kicks in (% above fair)"
L.OPT_HIGH_GUARD_ABOVE_TIP = "A price more than this far above Midas' fair price is replaced by the fair price. Same percent as Midas' \"above fair\"."
L.OPT_STANDALONE = "Work without Auctionator installed"
L.OPT_STANDALONE_TIP = "When Auctionator is not installed, Pactolus offers addons an Auctionator-compatible price service backed by Midas, so MasterCraft, OneForAll and others keep their Auctionator options. Takes effect after /reload. Does nothing when Auctionator is installed."
L.OPT_WELCOME = "Show a status message at login"
L.OPT_WELCOME_TIP = "Prints one line at login saying whether Pactolus is active. /pactolus welcome shows it again."
L.BELOW_FMT = "-%d%%"
L.ABOVE_FMT = "+%d%%"
L.OPT_VARIANT = "Old variant price: use the any-suffix price"
L.OPT_VARIANT_TIP = "Gear with a random suffix (\"of the Beast\") is priced per variant. When Midas's data for that variant is old and it has seen the item more recently under another suffix, the cheapest price of any suffix is used instead. A rarely listed variant is not valued at an old price."
L.OPT_VARIANT_DAYS = "Variant data is old after (days)"
L.OPT_VARIANT_DAYS_TIP = "Used by the option above. Variants are listed less often than plain items, so this is longer than the general limit."
L.MODE_MIDAS = "Midas"
L.MODE_AUCTIONATOR = "Auctionator (pass-through)"
L.METRIC_CURRENT = "Current lowest"
L.METRIC_FAIR = "Fair market"
L.METRIC_LIVE = "Live"
L.METRIC_QUICK = "Quick sell"
L.METRIC_DEPTH = "Cheapest units average"
L.OPT_DEPTH_UNITS = "Units for the cheapest units average"
L.OPT_DEPTH_UNITS_TIP = "How many of the cheapest listings the \"Cheapest units average\" price averages, as Midas saw them in its last full scan. Without a recent full scan the current lowest price is used."
L.POLICY_MIDAS_FIRST = "Always Midas when it has a price"
L.POLICY_UNLESS_STALE = "Midas unless out of date"
L.POLICY_FRESHEST = "Whichever is newer"

-- options: Callers page
L.CALLERS_TITLE = "Callers"
L.CALLERS_HELP = "Addons that ask Auctionator for prices, by the name they use. Choose per addon whether it gets Midas prices or Auctionator's. Baganator reads prices through Syndicator, so set Syndicator for both. Addons with rules of their own have a page under Pactolus. Counters count price requests since login."
L.COL_ADDON = "Addon"
L.COL_SOURCE = "Price source"
L.COL_PRICE = "Midas price"
L.CALLER_DISENCHANT = "%s (disenchant)"
L.CALLER_CRAFTING = "%s (crafting)"
L.CALLER_NATIVE_MIDAS = "%s (reads Midas)"
L.CALLER_FROM_ADDON = "%s (%s)"
L.NOT_SEEN = "(not seen yet)"
L.DEFAULT_FMT = "Default (%s)"
L.STATS_FMT = "%d requests: %d Midas, %d fallback, %d pass-through"
L.PAGE_FMT = "Page %d of %d"
L.PREV = "Previous"
L.NEXT = "Next"
L.RESET_ALL = "Reset all to default"
L.RESET_CONFIRM = "Click again to confirm"
L.TIP_SOURCE_TITLE = "Price source"
L.TIP_SOURCE_BODY = "Click to cycle: default, Midas, Auctionator (pass-through). Auctionator is still used when Midas has no price."
L.TIP_SOURCE_NO_AUCTIONATOR = "Auctionator is not installed, so Midas is the only source. Anything you chose before is kept for when Auctionator is back."
L.MODE_MIDAS_ONLY = "Midas (only source)"
L.TIP_PRICE_TITLE = "Midas price"
L.TIP_PRICE_BODY = "Click to cycle: default, current lowest, fair market, live, quick sell, cheapest units average."

-- caller modules
L.OPT_FF_AHCUT = "Take the auction house cut off prices"
L.OPT_FF_AHCUT_TIP = "Forever Fishing values a catch at the full auction price. When on, it gets 95% of the price, what a sale at your faction's auction house would pay you. Other addons are not affected."
L.FF_AHCUT_SHORT = "AH cut"
L.OPT_FF_AHCUT15 = "Use the 15% cut of a neutral auction house"
L.OPT_FF_AHCUT15_TIP = "With the cut switched on, take 15% instead of 5%: what a sale at a neutral auction house (Booty Bay, Gadgetzan, Everlook) would pay you."
L.FF_AHCUT15_SHORT = "15%"
L.OPT_FF_BADGE = "Show the cut badge on the Forever Fishing bar"
L.OPT_FF_BADGE_TIP = "A small badge on the fishing bar shows the cut Forever Fishing's prices take and changes it with a click. Drag it to move it, right-click to hide it; this switch brings it back."
L.FF_BADGE_OFF = "AH cut: off"
L.FF_BADGE_5 = "AH cut: 5%"
L.FF_BADGE_15 = "AH cut: 15%"
L.FF_BADGE_TIP_TITLE = "Pactolus: auction house cut"
L.FF_BADGE_TIP_BODY = "Click: off, 5%, 15%. Drag: move. Right-click: hide (Settings > AddOns > Pactolus > ForeverFishing brings it back)."
L.HELP_BADGE = "put the ForeverFishing cut badge back in its place"

-- messages
L.OPTIONS_UNAVAILABLE = "The settings menu is not available yet. Your choices are kept."
L.CANNOT_OPEN_IN_COMBAT = "The settings menu cannot be opened in combat."
L.ENABLED_NOW = "Midas prices for other addons: %s."

-- /pactolus status
L.STATUS_VERSION = "version %s"
L.STATUS_MIDAS = "Midas:"
L.STATUS_MIDAS_READY = "ready"
L.STATUS_MIDAS_NOT_READY = "loaded, not ready (answers pass through)"
L.STATUS_MIDAS_MISSING = "not loaded (answers pass through)"
L.STATUS_NO_EVENTS = "no update events hooked"
L.STATUS_AUCTIONATOR = "Auctionator:"
L.STATUS_AUCTIONATOR_MISSING = "API not found, nothing is wrapped"
L.STATUS_STANDALONE = "Auctionator is not installed: Pactolus stands in for its price API, every price comes from Midas."
L.STATUS_WRAPPED = "wrapped %d functions (%s)"
L.STATUS_NOT_FOUND = "not found: %s"
L.STATUS_REASONS = "Price answers this session: %s"
L.REASON_midas = "Midas"
L.REASON_guard = "Midas fair price (guard)"
L.REASON_highguard = "Midas fair price (upper guard)"
L.REASON_anysuffix = "any-suffix price"
L.REASON_nomidas = "Auctionator (no Midas price)"
L.REASON_midasdown = "Auctionator (Midas not ready)"
L.REASON_stale = "Auctionator (Midas data old)"
L.REASON_fresher = "Auctionator (fresher)"
L.REASON_none = "no price anywhere"
L.STATUS_LAST_SCAN = "Midas last own scan: %s"
L.STATUS_NO_SCAN = "Midas has no own scan yet."
L.STATUS_LISTENERS = "Update callbacks relayed: %d"
L.STATUS_SETTINGS = "Routing %s. Default source: %s, price: %s, policy: %s, out of date after %d d."
L.STATUS_NO_CALLERS = "No addon has asked for a price yet."

-- /pactolus item
L.ITEM_USAGE = "Usage: /pactolus item <item id or item link>"
L.ITEM_HEADER = "Item %d"
L.ITEM_VARIANT = "Variant: %s"
L.ITEM_BASE = "Any suffix (cheapest of all variants): Auctionator %s, Midas current %s"
L.ITEM_PASSTHROUGH = "pass-through (Auctionator)"

-- /pactolus help
L.HELP_TITLE = "commands:"
L.HELP_OPEN = "open the settings"
L.HELP_CALLERS = "open the Callers page"
L.HELP_STATUS = "show what is wrapped and what each addon got"
L.HELP_ITEM = "compare Auctionator and Midas for one item"
L.HELP_ONOFF = "switch Pactolus on or off"
L.HELP_MISSES = "items Midas had no price for this session ('clear' resets, 'scan' asks Midas to scan them)"
L.BADGE_RESET = "The ForeverFishing cut badge is back in its place."
L.HELP_WELCOME = "show the login status message now; 'on' or 'off' to keep or hide it"

-- /pactolus status (guard line)
L.STATUS_GUARD = "Sanity guard: %s (more than %d%% below fair, the fair price is used). Used %d times this session."
L.STATUS_HIGH_GUARD = "Upper price guard: %s (more than %d%% above fair, the fair price is used). Used %d times this session."
L.STATUS_VARIANT = "Old variant prices: %s (variant data older than %d d uses the any-suffix price). Used %d times this session."

-- /pactolus misses
L.MISSES_NONE = "No misses yet: every routed request found a Midas price."
L.MISSES_HEADER = "Midas had no price for %d item(s) this session (most asked first):"
L.MISSES_ROW = "  %s x%d - %s"
L.MISSES_AUCTIONATOR = "Auctionator answered %s"
L.MISSES_NOBODY = "no price anywhere"
L.MISSES_MORE = "  ... and %d more"
L.MISSES_HINT = "Scanning these at the auction house gives Midas prices for them: open it and type /pactolus misses scan."
L.MISSES_CLEARED = "Misses cleared."
L.MISSES_SCAN_STARTED = "Asked Midas to scan %d item(s). Their prices reach other addons when it finishes."
L.MISSES_SCAN_NOMIDAS = "Midas is not ready, so it cannot scan."
L.MISSES_SCAN_EMPTY = "Nothing to scan: no item on the misses list can be scanned (gear with random suffixes cannot)."
L.MISSES_SCAN_closed = "Open the auction house first: Midas scans there."
L.MISSES_SCAN_busy = "Midas is scanning already. Try again when it is done."
L.MISSES_SCAN_fresh = "Midas scanned or searched a moment ago. Try again in a minute."
L.MISSES_SCAN_unsupported = "This client cannot run a quick scan for items."
L.MISSES_SCAN_OTHER = "Midas did not start the scan (%s)."
L.MISSES_ITEM_FALLBACK = "item %s"

-- login greeting
L.WELCOME_OK = "Active. Addons that ask Auctionator for prices now receive Midas prices, with Auctionator as the fallback."
L.WELCOME_NO_UPDATES = "Active. Addons that ask Auctionator for prices now receive Midas prices. This Auctionator does not announce price updates, so addons such as MasterCraft refresh on their own timer (about a minute) instead of instantly."
L.WELCOME_MIDAS_WARMING = "Waiting for Midas to finish loading. Addons receive Auctionator prices until it is ready."
L.WELCOME_NO_MIDAS = "Midas was not found. All price requests go to Auctionator."
L.WELCOME_NO_AUCTIONATOR = "Auctionator is not loaded and the stand-in is switched off, so there is nothing to answer for. Enable Auctionator, or turn the stand-in on in the settings."
L.WELCOME_NEITHER = "Neither Midas nor Auctionator was found, so Pactolus has nothing to do. Enable Midas (and Auctionator, if you use it)."
L.WELCOME_STANDALONE = "Active without Auctionator: addons that ask for Auctionator prices receive Midas prices only."
L.WELCOME_OFF = "Switched off. Addons receive Auctionator's own prices. /pactolus on switches it back on."
L.WELCOME_HINT = "/pactolus opens the settings. /pactolus welcome off hides this message."
L.WELCOME_NOW = "Login message is now %s."
