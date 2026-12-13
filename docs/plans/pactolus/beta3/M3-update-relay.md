# M3: Midas READY goes only to callers that were answered while it was not ready (REQ-021, DEC-016)

## Problem
Pactolus relays Midas events as Auctionator "database updated" callbacks. `READY` fires at every login, so addons that
record "prices updated now" at each callback (OneForAll's `lastAH`, MasterCraft's saved Auctionator time) showed fresh
timestamps without any scan.

## Evidence
- Midas events (`Midas/API.lua`): `READY` (saved data loaded), `SCAN_COMPLETE` (own scan stored), `IMPORT_COMPLETE`
  (foreign data merged), `SERVER_PRICES_LOADED` (once after `READY`). `GetLastScanTime()` is the time of the last own
  full scan; no event carries it, and the callbacks we relay carry no payload.
- A caller asked while Midas was not ready was answered from Auctionator (or nothing). Only that caller holds an
  answer that `READY` makes wrong.

## Decision (the user chose the middle option)
1. A routed lookup answered with reason `midasdown` marks its caller as needing a refresh.
2. `READY` relays only to marked callers, then clears the marks. `SCAN_COMPLETE`, `IMPORT_COMPLETE`,
   `SERVER_PRICES_LOADED` and settings changes still relay to every routed caller: their data really changed.
3. `/pactolus status` shows Midas' last own scan date (`GetLastScanTime`) next to its state.
4. Residual, documented: `SERVER_PRICES_LOADED` still counts as a data change at login, because server prices alter
   answers; a caller that treats every callback as "scanned now" can still show that after it.

## Tests
A caller answered while Midas was not ready gets the `READY` relay; a caller answered when ready does not; other events
reach everyone; marks are cleared after a relay; marks are capped; a mutation (relay `READY` to all) fails.

## Status
Implemented 2026-12-13 (`Wrapper.lua`, `Resolver.LastScan`, `/pactolus status`). More than 64 marked callers falls back to relaying `READY` to every routed caller. Mutation checks (READY to all; no overflow fallback) fail the new tests. 67 tests pass.
