# Pactolus changelog

## 0.1.7 - alpha 2

Test build: the Forever Fishing cut badge now shows on its fishing bar, plus lighter price lookups, a scan for items Midas has no price for, a new price choice, a Forever Fishing cut badge and a refresh when the auction house closes.

### Added
- `/pactolus misses scan` asks Midas to scan the items it had no price for (open the auction house first). Their prices reach other addons when the scan ends.
- Price choice "Cheapest units average": what buying a few units costs, from Midas' last full scan (5 units by default, adjustable). Without a recent full scan it gives the current lowest price.
- Forever Fishing: a neutral auction house option (15% instead of 5%), and a small badge on its fishing bar that shows the cut and changes it with a click. Drag it to move it, right-click to hide it (`/pactolus badge` brings it back).

### Changed
- Lighter on price lookups when Auctionator is installed: a price with fresh Midas data is answered without asking Auctionator or reading Midas' exact age, and age and "exact" lookups skip the price guards. The answers are the same.
- Addons are told to refresh when you close the auction house, since searches and Live Snipe move prices without any scan.

### Fixed
- The Forever Fishing cut badge appeared on the wrong window and so never showed. It now sits on the fishing bar, and shows whenever the bar is open.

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

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
