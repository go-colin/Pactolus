# M5: decision trace, and disenchant tracing confirmed (REQ-023, DEC-018)

## Problem
Finding out why an item came from Auctionator took a read of the code each time. And the notes said "disenchant does not
come from Pactolus", which the user doubted.

## Evidence (disenchant)
- MasterCraft (`Loot.lua`, 474-486): each disenchant material's price is `ns.PriceSane(itemID)` ->
  `ns.Price(itemID)` -> `GetAuctionPriceByItemID("Mastercraft", id)`, multiplied by chance and quantity, then `AfterCut`.
  It never calls Auctionator's `GetDisenchantPriceByItemLink`. OneForAll's disenchant value is built the same way from
  its material prices.
- So disenchant values in those addons **do** trace through Pactolus to Midas, per material. The user's example (Sacrificial
  Sword): Small Radiant Shard 1g 13s 81c x 1 x 0.95 (the 5% cut) = 1g 8s 12c, which matches MasterCraft's 1g 8s 11c; Midas'
  own line (~1g 13s) is the same price before the cut.
- Not wrapped, and no mounted addon calls them: `GetDisenchantPriceBy*` and `GetVendorPriceBy*` (Jettison and ForeverFishing
  are not mounted, so unknown).

## Decision
1. Per-reason counters (Midas, guard, any-suffix, no Midas price, Midas not ready, stale, fresher, no price) in
   `/pactolus status`, session only.
2. `/pactolus item` names the reason for the answer it computes.
3. Documentation: the Known limits wording changes from "disenchant lookups are not changed" to what is true: Auctionator's
   own disenchant function is untouched, and addons that value disenchants from material prices already get Midas prices.
4. Deferred, needs evidence: counting calls to the unwrapped functions per caller (decide on wrapping them from data).

## Tests
Each reason increments its counter; `/pactolus item` prints the reason; counters reset per session and are not saved.

## Status
Implemented 2026-12-13: `ns.reasonCounts` (price answers only, session), `/pactolus status` line "Price answers this session", `/pactolus item` prints readable reasons (`Locale.lua` `REASON_*`); README, CURSEFORGE.md and HANDOFF.md reworded. The changelog wording is handled with M6. 68 tests pass.
