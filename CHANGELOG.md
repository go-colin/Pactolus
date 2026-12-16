# Pactolus changelog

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
