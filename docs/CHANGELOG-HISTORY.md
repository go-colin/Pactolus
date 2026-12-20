# Pactolus changelog history

Earlier releases, newest first. `CHANGELOG.md` holds only the release being shipped: CurseForge and GitHub show it as
that file's changelog, and each earlier file keeps its own. When you start a release, move the section from
`CHANGELOG.md` to the top of this file (below this introduction), then write the new section.

## 0.1.7 - alpha 1

Test build: lighter price lookups, a scan for items Midas has no price for, a new price choice, a Forever Fishing cut badge and a refresh when the auction house closes.

### Added
- `/pactolus misses scan` asks Midas to scan the items it had no price for (open the auction house first). Their prices reach other addons when the scan ends.
- Price choice "Cheapest units average": what buying a few units costs, from Midas' last full scan (5 units by default, adjustable). Without a recent full scan it gives the current lowest price.
- Forever Fishing: a neutral auction house option (15% instead of 5%), and a small badge on its fishing bar that shows the cut and changes it with a click. Drag it to move it, right-click to hide it (`/pactolus badge` brings it back).

### Changed
- Lighter on price lookups when Auctionator is installed: a price with fresh Midas data is answered without asking Auctionator or reading Midas' exact age, and age and "exact" lookups skip the price guards. The answers are the same.
- Addons are told to refresh when you close the auction house, since searches and Live Snipe move prices without any scan.

### Known limits
- Test build: nothing here has been tried in game yet. Please report anything that behaves differently from 0.1.6.
- `/pactolus misses scan` only works with the auction house open, and only for items Midas can scan: gear with random suffixes is scanned through its base item. Midas decides when a scan may start and may say "try again in a minute".
- "Cheapest units average" cannot price a suffix variant of gear on its own: it uses the current lowest price there.
- An addon that only listens for price updates, and never asks for a price, is not listed.
- Addons that read Auctionator's saved data directly instead of asking for a price (GoldSense and Auctionator PriceTracker, for example) are not affected.
- Disenchant values use Midas prices. Auctionator's own auction price line in tooltips still shows Auctionator's numbers.
- Suffix gear on non-English clients needs Auctionator installed to be priced per variant.
- MasterCraft and OneForAll ask for gear by item ID, so they get the cheapest variant.
- Midas does not announce single-item searches, synced prices or spike repairs, so addons pick those up when they next ask.
- Made for WoW Forever (interface 16001).

## 0.1.6 - beta 1

New price options, an optional auction house cut for Forever Fishing, a Callers page that follows the addons you actually run, and fewer needless refreshes. Everything since 0.1.5.

### Added
- Price choice "Quick sell": Midas' price for selling fast. Current lowest stays the default.
- "Guard against inflated prices", off by default: a price more than 200% above Midas' fair price (adjustable) is replaced by the fair price.
- Forever Fishing: optionally take the 5% auction house cut off its prices (Settings > AddOns > Pactolus > ForeverFishing), off by default. No other addon is affected.
- The Callers page names the addon folder behind a request when it differs from the name the addon sends, and says what "Auctionator" and "Reagent Search" are.

### Changed
- Both price guards are now set the way Midas words it: percent below fair (default -75%) and percent above fair (default +200%). Your old settings are converted and behave as before.
- The Callers page lists your installed addons and any addon that asks for a price, as soon as it asks. ItemTree and Jettison read Midas themselves and appear only if they ask. Your earlier choices are kept.
- Lighter on bulk price lookups from bag and inventory addons.
- At login, only addons that had already asked for a price are told to refresh.

### Fixed
- The "Live" price choice no longer answers with an old reading that a later scan has overtaken.
- Prices saved by a Midas Quick Scan reach other addons without waiting.
- An aborted or failed scan is no longer announced as a new scan.
- An addon that registers for update notices again and again no longer crowds out others.

### Known limits
- Beta: not everything here has been tested in game. Please report anything that behaves differently from 0.1.5.
- An addon that only listens for price updates, and never asks for a price, is not listed.
- Addons that read Auctionator's saved data directly instead of asking for a price (GoldSense and Auctionator PriceTracker, for example) are not affected.
- Disenchant values use Midas prices. Auctionator's own auction price line in tooltips still shows Auctionator's numbers.
- Suffix gear on non-English clients needs Auctionator installed to be priced per variant.
- MasterCraft and OneForAll ask for gear by item ID, so they get the cheapest variant.
- Midas does not announce single-item searches, synced prices or spike repairs, so addons pick those up when they next ask.
- Made for WoW Forever (interface 16001).

## 0.1.6 - alpha 4

Test build: the Callers page shows which addon is behind each request and updates while it is open.

### Added
- When an addon asks for prices under a name that differs from its folder, the Callers page and `/pactolus status` show the folder too.

### Changed
- A new caller appears on an open Callers page without reopening it.

### Known limits
- Test build. These changes and the Forever Fishing option from alpha 3 are not tested in game yet. Please report anything that behaves differently.
- An addon appears once it has asked for a price (installed MasterCraft, Syndicator, OneForAll and Forever Fishing are listed from the start). An addon that only listens for price updates is not listed.
- Disenchant values use Midas prices. Auctionator's own auction price line in tooltips still shows Auctionator's numbers.
- Suffix gear on non-English clients needs Auctionator installed to be priced per variant.
- MasterCraft and OneForAll ask for gear by item ID, so they get the cheapest variant.
- Midas does not announce single-item searches, synced prices or spike repairs, so addons pick those up when they next ask.
- Made for WoW Forever (interface 16001).

## 0.1.6 - alpha 3

Test build: an optional auction house cut for Forever Fishing, and an aborted Midas scan no longer makes addons refresh.

### Added
- Forever Fishing: optionally take the 5% auction house cut off the prices it gets (Settings > AddOns > Pactolus > ForeverFishing), off by default. No other addon is affected.

### Changed
- The Callers page lists the addons you have installed and any addon that asks for a price. ItemTree and Jettison read Midas themselves and appear only if they ask.
- Your earlier per-addon choices are kept.

### Fixed
- A full or price scan that was aborted or failed is no longer announced to other addons as a new scan.

### Known limits
- Test build, the changes above are not tested in game yet. Please report anything that behaves differently from alpha 2.
- Disenchant values use Midas prices. Auctionator's own auction price line in tooltips still shows Auctionator's numbers.
- Suffix gear on non-English clients needs Auctionator installed to be priced per variant.
- MasterCraft and OneForAll ask for gear by item ID, so they get the cheapest variant.
- Midas does not announce single-item searches, synced prices or spike repairs, so addons pick those up when they next ask.
- Made for WoW Forever (interface 16001).

## 0.1.6 - alpha 2

Test build: other addons refresh after a Midas Quick Scan, there are two new price options, and logins are quieter.

### Added
- Price choice "Quick sell": Midas' price for selling fast. Current lowest stays the default.
- "Guard against inflated prices", off by default: a price above 300% of Midas' fair price (adjustable) is replaced by the fair price.
- The Callers page says what "Auctionator" (disenchant values) and "Reagent Search" (crafting costs) are.

### Changed
- When Midas loads its server prices at login, only addons that had already asked for a price are told to refresh.

### Fixed
- Prices saved by a Midas Quick Scan now reach other addons without waiting.

### Known limits
- Test build, not tested in game yet. Please report anything that behaves differently from 0.1.5.
- Disenchant values use Midas prices. Auctionator's own auction price line in tooltips still shows Auctionator's numbers.
- Suffix gear on non-English clients needs Auctionator installed to be priced per variant.
- MasterCraft and OneForAll ask for gear by item ID, so they get the cheapest variant.
- Midas does not announce single-item searches, synced prices or spike repairs, so addons pick those up when they next ask.
- Made for WoW Forever (interface 16001).

## 0.1.6 - alpha 1

Test build: pricing many items at once is cheaper, and an addon that registers for update callbacks again and again no longer crowds out others.

### Changed
- Pactolus no longer works out how old Midas' data is when nobody will read it: price lookups with no Auctionator price (always the case without Auctionator) skip it, which makes bulk lookups from bag and inventory addons cheaper. Prices and ages answered are unchanged.
- An addon that registers the same update callback more than once is told once per Midas change, and each addon keeps at most 8 callbacks (its newest), so one addon can no longer use up the room other addons need.

### Known limits
- Test build, not tested in game yet. Please report anything that behaves differently from 0.1.5.
- The limits listed for 0.1.5 still apply (see docs/CHANGELOG-HISTORY.md on GitHub).
- Made for WoW Forever (interface 16001).

## 0.1.5

First full release. Pactolus answers other addons' Auctionator price requests with Midas prices, per addon, and works with or without Auctionator.

### Added
- Routes `Auctionator.API.v1` price, age and "is exact" lookups by the calling addon. MasterCraft, Syndicator (and so Baganator), OneForAll, ForeverFishing and any other caller get Midas prices by default; any addon can be switched back to Auctionator.
- Works without Auctionator installed: Pactolus then offers an Auctionator-compatible price service backed by Midas, so those addons keep their Auctionator options and prices. It appears only when Midas is installed; a setting turns it off (takes effect after /reload).
- Price choice: current lowest (default), fair market or live price. Fallback rule: Midas unless its data is out of date (3 days by default) and Auctionator's is newer; "always Midas" and "newest data wins" are also available.
- Random-suffix gear ("of the Beast") is priced per variant, with or without Auctionator. When a variant's data is old (7 days by default, adjustable) or missing, the cheapest price across suffixes is used.
- Sanity guard: a freak low price (under 25% of the fair price by default) is replaced by the fair price. Adjustable or off.
- Addons are told when Midas prices change, so MasterCraft and others refresh without waiting.
- Settings page (Settings > AddOns > Pactolus) with a Callers page: choose price source and price type per addon.
- `/pactolus status` (how many answers each rule gave this session, when Midas last scanned), `/pactolus item <id or link>` (compare Auctionator and Midas, with the rule behind each answer), `/pactolus misses`, `/pactolus on|off`, `/pactolus welcome [on|off]`.
- A one-line login message for each case: both addons, Midas only, Auctionator only, neither. Can be turned off.
- Listed under Auctions in the in-game AddOns list, with its own icon.

### Changed
- Ages are counted from the exact time Midas last scanned an item, so data from a few hours ago reads 0 days instead of "1 day" just after midnight.
- Without Auctionator every addon gets Midas; the Callers page says so and your saved choices come back with Auctionator.
- When Midas finishes loading, only the addons answered before it was ready are told to refresh, so addons that stamp the time of the last update no longer show "just scanned" at every login. Scans, imports and server prices still tell every addon.

### Fixed
- `/pactolus misses` no longer lists items that can never be sold at the auction house: Hearthstone, quest items, keys and soulbound items. Bind-on-equip pieces you have equipped, or hold as a bound copy in your bags, are left out too. Their prices are still answered when asked.

### Known limits
- Suffix names are matched in English, the language Midas stores them in. On other client languages a variant falls back to the any-suffix price.
- MasterCraft and OneForAll ask for gear by item ID, so their tooltips show the any-suffix price (the cheapest variant). Syndicator and ItemTree ask by link and get variant prices.
- Disenchant values that an addon works out from material prices (MasterCraft does) already use Midas. Auctionator's own disenchant, vendor, shopping-list and search functions are not changed.
- Midas loading its server prices at login still counts as a price change for every addon.
- A bind-on-equip item that is bound only in your bank is not recognised, so it can still appear in `/pactolus misses`.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house, and labels every price that comes through the Auctionator API "Auctionator", even when it is Midas data.
- Made for WoW Forever (interface 16001).

## 0.1.4 - beta 4

Suffix gear is priced without Auctionator, soulbound items stay out of the misses list, and logins are quieter.

### Added
- `/pactolus status` shows how many price answers each rule gave this session (Midas, guard, any-suffix price, Auctionator because Midas has no price or is not ready, and so on) and when Midas last scanned. `/pactolus item` names the rule behind each answer.
- Random-suffix gear ("of the Beast") is priced per variant when Auctionator is not installed, or has not loaded the item yet: the suffix is read from the item link's own name and looked up in Midas. The old-variant and any-suffix settings apply as before.
- A login message for each case: Midas only, Auctionator only, neither (Pactolus then has nothing to do).

### Changed
- Without Auctionator installed every addon gets Midas, since there is nothing to pass requests to. The Callers page says so and its source button is disabled; your saved choices come back when Auctionator does.
- The stand-in for Auctionator's price service appears only when Midas is installed.
- When Midas finishes loading, only the addons that were answered before it was ready are told to refresh. Scans, imports and server prices still tell every addon. Addons that stamp the time of the last update no longer show "just scanned" at every login because of Midas loading.

### Fixed
- `/pactolus misses` no longer lists items that can never be sold at the auction house: Hearthstone, quest items, keys and soulbound items (by item type). Their prices are still answered when asked.

### Known limits
- Suffix names are matched in English, the language Midas stores them in. On other client languages a variant falls back to the any-suffix price.
- MasterCraft and OneForAll ask for gear by item ID, so their tooltips show the any-suffix price (the cheapest variant). Syndicator and ItemTree ask by link and get variant prices.
- Disenchant values that an addon works out from the prices of the materials (MasterCraft does) already use Midas. Auctionator's own disenchant, vendor, shopping-list and search functions are not changed.
- Midas loading its server prices at login still counts as a price change for every addon.
- An item that became soulbound in your bags (a bind-on-equip piece you equipped) cannot be recognised from its ID, so it can still appear in `/pactolus misses`.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house, and labels every price that comes through the Auctionator API "Auctionator", even when it is Midas data.
- Made for WoW Forever (interface 16001).

## 0.1.4 - beta 2

Auctionator is now optional, and ages read correctly.

### Added
- Works without Auctionator installed. Pactolus then offers the other addons an Auctionator-compatible price service backed by Midas, so MasterCraft, OneForAll and Syndicator keep their Auctionator options and prices instead of switching them off. Settings has a switch ("Work without Auctionator installed", on by default, takes effect after /reload). Nothing is created when Auctionator is installed. `/pactolus status` says when it is active.

### Fixed
- Ages are counted from the exact time Midas last scanned an item. Data from a few hours ago now reads 0 days instead of "1 day" just after midnight, so MasterCraft no longer labels fresh Midas prices "Auctionator (1d old)", and "newest data wins" no longer prefers an Auctionator price that is actually older.
- Quest items (Nimboya's Pike, Shrunken Head ...) are left out of `/pactolus misses`: they are never on the auction house, so having no price is expected. Their lookups are answered as before.

### Known limits
- Disenchant, vendor, shopping-list and search lookups are not changed; Midas has no equivalent.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house, and labels every price that comes through the Auctionator API "Auctionator", even when it is Midas data.
- Made for WoW Forever (interface 16001).

## 0.1.4 - beta 1 (first public beta)

Pactolus answers other addons' Auctionator price requests with Midas prices. Auctionator stays the fallback.

### Added
- Routes `Auctionator.API.v1` price, age and "is exact" lookups by the calling addon. MasterCraft, Syndicator (and so Baganator), OneForAll, ForeverFishing and any other caller get Midas prices by default; any caller can be switched back to Auctionator.
- Price choice: current lowest (default), fair market or live price.
- Fallback rule: Midas unless its data is out of date (default 3 days) and Auctionator's is newer. "Always Midas" and "newest data wins" are also available.
- Gear with a random suffix ("of the Beast") is priced per variant, using the same key Auctionator uses. When a variant's Midas data is old (7 days by default, adjustable) and the item was seen more recently under another suffix, the any-suffix price is used instead; the same applies when no one has a price for the variant.
- Sanity guard: a freak low price (under 25% of the fair price by default) is replaced by the fair price. Adjustable or off.
- Addons are told when Midas prices change, so MasterCraft and others refresh without waiting.
- Settings page (Settings > AddOns > Pactolus) with a Callers page: choose price source and price type per addon.
- `/pactolus status`, `/pactolus item <id or link>` (compare Auctionator and Midas), `/pactolus misses` (items Midas had no price for), `/pactolus on|off`, `/pactolus welcome [on|off]`.
- One-line status message at login (can be turned off).
- Listed under Auctions in the in-game AddOns list, with its own metallic gold coin and river icon.

### Known limits
- Disenchant, vendor, shopping-list and search lookups are not changed; Midas has no equivalent.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house.
- Made for WoW Forever (interface 16001).
