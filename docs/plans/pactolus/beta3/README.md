# Pactolus 0.1.4 beta 3: milestone plans

Written 2026-12-13 from the user's in-game findings and a read-only trace of the installed addons (MasterCraft,
OneForAll, Syndicator, ItemTree, Midas, Auctionator) and their saved variables. Each milestone has its own file:
problem, evidence, decision, change, tests, acceptance. Requirement and decision IDs are in `../REQUIREMENTS.md` and
`../IMPLEMENTATION-MATRIX.md` (REQ-019..REQ-024, DEC-014..DEC-019).

| Milestone | File | One line |
|---|---|---|
| M1 | `M1-never-listed-items.md` | Items that can never be on the auction house are not "misses". |
| M2 | `M2-standalone-coherence.md` | The stand-in needs Midas; messages for every Midas/Auctionator combination; the Callers page without Auctionator. |
| M3 | `M3-update-relay.md` | Midas `READY` goes only to callers that were answered while Midas was not ready. |
| M4 | `M4-suffix-gear.md` | Suffix gear keys from the item name when Auctionator's helper is missing or not ready; where tooltips can and cannot show variants. |
| M5 | `M5-decision-trace-and-disenchant.md` | Reason counters in `/pactolus status`; the reason in `/pactolus item`; disenchant tracing confirmed and the docs corrected. |
| M6 | `M6-changelog-per-release.md` | `CHANGELOG.md` carries only the current release; history moves to an archive. |

Order: M1, M2, M3 (independent), M4, M5, M6. Every milestone ships with offline tests, and the new tests are checked
by mutation (the change disabled, the test must fail). Nothing here has been run in game.

Out of scope, by decision: wrapping TSM, RECrystallize or Oribos price APIs (the user uses none of them), changing the
price lines Auctionator draws itself (the supported addons can hide them and show their own), a freak-high-price
guard (the market moves, only freak lows skew a price), per-item rules, per-caller stale limits.
