# Pactolus changelog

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
