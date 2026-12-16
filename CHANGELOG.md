# Pactolus changelog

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
