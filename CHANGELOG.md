# Pactolus changelog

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
