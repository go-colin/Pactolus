# Pactolus changelog

## 0.1.4 - beta 3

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
