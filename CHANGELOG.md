# Pactolus changelog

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
