# Pactolus changelog

## 0.1.6 - alpha 1

Test build: pricing many items at once is cheaper, and an addon that registers for update callbacks again and again no longer crowds out others.

### Changed
- Pactolus no longer works out how old Midas' data is when nobody will read it: price lookups with no Auctionator price (always the case without Auctionator) skip it, which makes bulk lookups from bag and inventory addons cheaper. Prices and ages answered are unchanged.
- An addon that registers the same update callback more than once is told once per Midas change, and each addon keeps at most 8 callbacks (its newest), so one addon can no longer use up the room other addons need.

### Known limits
- Test build, not tested in game yet. Please report anything that behaves differently from 0.1.5.
- The limits listed for 0.1.5 still apply (see docs/CHANGELOG-HISTORY.md on GitHub).
- Made for WoW Forever (interface 16001).

Earlier releases are listed in docs/CHANGELOG-HISTORY.md on GitHub.
