# Pactolus implementation matrix

- Requirements: [REQUIREMENTS.md](REQUIREMENTS.md)
- Integration owner: Claude (single agent)
- Updated: 2026-12-11
- Evidence directory: `tests/` (offline harness); in-game evidence none yet

## Implementation coverage

| Row | REQ IDs | Target(s) | Slice / observable result | Dependencies / order | Owner | Implementation files | Status | Validation IDs / remaining work |
|---|---|---|---|---|---|---|---|---|
| IMP-001 | REQ-001, 002, 003, 004, 005, 008, 009, 011 | forever | S01: a routed `callerID` gets the Midas price/age/exactness by the chosen metric and policy; Auctionator is the fallback; everything else passes through | none | Claude | `Core.lua`, `Resolver.lua`, `Wrapper.lua` | implemented | V-001, V-002; V-010 (in game) |
| IMP-002 | REQ-006 | forever | S02: Midas scan/import/server events and setting changes fire the `RegisterForDBUpdate` callbacks of routed callers, coalesced and trapped | IMP-001 | Claude | `Wrapper.lua` | implemented | V-002; V-011 and Q-003 (in game) |
| IMP-003 | REQ-007, 011 | forever | S03: native Settings category (5 settings) and Callers canvas subcategory with per-caller source/price cycling, paging, reset | IMP-001 | Claude | `Options.lua` | implemented | V-002 (stub smoke only); V-012 (in game) |
| IMP-004 | REQ-010 | forever | S04: `/pactolus`, `callers`, `status`, `item`, `on`, `off` | IMP-001, IMP-003 | Claude | `Commands.lua` | implemented | V-002; V-013 (in game) |
| IMP-005 | REQ-012 | forever | S05: complete enUS catalog, fallback, locale registration | none | Claude | `Locale.lua` | implemented | V-002; translations: none shipped |
| IMP-006 | REQ-013 | forever | S06: controller assessment recorded; stock controls only | IMP-003 | Claude | `docs/plans/pactolus/REQUIREMENTS.md` | implemented (assessment only) | V-014 (not run) |
| IMP-007 | REQ-014 | forever | S07: TOC, load order, optional deps | none | Claude | `Pactolus.toc` | implemented | V-001; V-015 (in game) |
| IMP-008 | REQ-018 | forever | S08: stand-in `Auctionator.API.v1` when no Auctionator is installed; setting; status line | IMP-001, IMP-002 | Claude | `Standalone.lua`, `Wrapper.lua`, `Core.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `Pactolus.toc` | implemented | V-002 (offline, 59 tests); in game with Auctionator disabled: not run |

Statuses: `planned`, `in progress`, `implemented`, `verified`, `blocked`, `deferred`, `superseded`. `Implemented` does not mean acceptance passed; `verified` requires evidence for that row's criteria and selected targets. No row is `verified`: nothing has run in the game.

## Validation evidence

| ID | REQ IDs / slice | Target and observed build | Mode | Exact addon revision / dirty-state reference | Procedure / fixture and expected result | Observed result / evidence path | Status |
|---|---|---|---|---|---|---|---|
| V-001 | REQ-014 / S07 | forever (pinned snapshot, no client) | static | no commit; files as of 2026-12-11 | `node validate-addon.mjs Pactolus --target forever` (wow-addon-dev 3.0.2) | 1 TOC, 6 references, no findings | pass |
| V-002 | REQ-001-012 / S01-S05 | none (stubbed Lua 5.1 via lupa) | static / offline unit | no commit; files as of 2026-12-11 | `python3 tests/run_tests.py`: 30 tests with stubbed Auctionator, Midas, Settings and frames. Routing, pass-through, fallback, all three policies, metrics, ages, links, error passthrough, callbacks, saved-variable repair, caps, missing addons, options registration, Callers page clicks, slash commands | 30 passed, 0 failed. Stubs follow the local Auctionator and Midas source; they do not prove the real objects behave the same. | pass |
| V-003 | REQ-007 / S03 | forever | design/visual comparison | n/a | no mock-up requested | n/a (user chose to implement directly) | not applicable |
| V-004 | REQ-007 / S03 | forever | simulator | n/a | UIForever or Witchcraft round not chosen yet | not run | not run |
| V-010 | REQ-001, 002 / S01 | forever, build unknown | in-game | n/a | With Midas scanned: `/pactolus item <id>` shows both sources; open MasterCraft with "Prices from: Auctionator first" and confirm its price equals the Midas value. Set Mastercraft to Auctionator on the Callers page; the price changes back | not run | not run |
| V-011 | REQ-006 / S02 | forever, build unknown | in-game | n/a | `/pactolus status` lists `RegisterForDBUpdate` as wrapped (or "not found", see Q-003); after a Midas scan MasterCraft refreshes without waiting 60 s | not run | not run |
| V-012 | REQ-007, 011 / S03 | forever, build unknown | in-game | n/a | Pactolus and Callers appear under Settings > AddOns; each control changes behavior; values survive `/reload` and a full restart; opening in combat is refused | not run | not run |
| V-013 | REQ-010 / S04 | forever, build unknown | in-game | n/a | `/pactolus status` and `item` output is readable and correct | not run | not run |
| V-014 | REQ-013 / S06 | forever | in-game (controller) | n/a | Callers page reachable and operable with a controller | not run (no device stated) | not run |
| V-015 | REQ-014 / S07 | forever 16001 | in-game | n/a | Addon loads with no Lua errors (BugSack) with: all three present; Midas absent; Auctionator absent | not run | not run |

Validation statuses: `pass`, `fail`, `not run`, `not applicable` (with reason), `stale`.

## Blocked, deferred or replaced work

| REQ / row IDs | State | Cause or scope decision / source | Next action and owner | Effect on delivery |
|---|---|---|---|---|
| REQ-008 (Midas variants of suffixed gear) | deferred (partial) | DEC-006: suffixed gear links stay on Auctionator in v1; needs Auctionator's suffix mapping or internals (Q-001) | Revisit after in-game checks / Colin decides | Syndicator/Baganator values of random-suffix gear still come from Auctionator |
| Auctionator's own tooltip lines | out of scope | A wrapper cannot change text Auctionator draws itself | none | OneForAll's Auctionator-drawn tooltip lines still show Auctionator prices |

## Resume checkpoint

- Updated by / at: Claude, 2026-12-11
- Repository / branch: none (plain folder, not under git)
- Exact HEAD revision: no commit
- Working tree: all files new: `Pactolus.toc`, `Locale.lua`, `Core.lua`, `Resolver.lua`, `Wrapper.lua`, `Options.lua`, `Commands.lua`, `docs/plans/pactolus/*`, `tests/run.lua`, `tests/run_tests.py`
- Last completed slice: S01 to S07 implemented (IMP-001 to IMP-007)
- Last verified state: V-001 and V-002 pass (static and offline only); no in-game evidence
- Current slice and pending edits: none
- Next executable action: in game, `/reload`, then `/pactolus status` and `/pactolus item <an item MasterCraft prices>`; record results as V-010 to V-015. If `RegisterForDBUpdate` shows as "not found", record that under Q-003.
- Open questions / blockers: Q-001 (gear suffix variants), Q-002 (Midas-native callers ItemTree/Jettison default), Q-003 (RegisterForDBUpdate on Forever), Q-004 (testing route), Q-005 (locales)
- Decisions to retain: DEC-001 to DEC-008 (REQUIREMENTS.md)
- Testing choice: pending (Witchcraft vs UIForever); to be asked when in-game testing starts
- Controller assessment: REQ-013 recorded; stock controls; hardware not run
- Options/localization: REQ-007, 011, 012 implemented; enUS only; no linguistic review; in-game menu discovery and persistence not run
- Read next: REQUIREMENTS.md (Decisions, Open questions), `Wrapper.lua`, `Resolver.lua`, `tests/run.lua`
- Drift since verification: none

## Coverage reconciliation

- Requirements missing matrix rows: none
- Implemented requirements awaiting acceptance: REQ-001 to REQ-007, REQ-009 to REQ-014 (in-game checks V-010 to V-015)
- Unresolved target-specific gaps: forever: Q-003; REQ-008 partial (suffixed gear)
- Remaining requested work: none beyond in-game acceptance and the deferred item above

## Change log
- 0.1.1 (2026-12-11): fix ADDON_ACTION_FORBIDDEN `Invite()` on /ginvite. Cause (taint.log): `Commands.lua` re-assigned the
  `SlashCmdList` global (`_G.SlashCmdList = _G.SlashCmdList or {}`), tainting it for Blizzard's `ImportAllListsToHash`.
  Now only adds the `PACTOLUS` key to the existing table. Tests: "writes no global except its own" (traps every global
  write, allowed: SLASH_PACTOLUS1, PactolusDB) and "loads without a SlashCmdList table". Mutation-checked against the old code.
  Rule going forward: never assign a Blizzard-owned global (REQ-scope guard).
- 0.1.2 (2026-12-11): suffix-variant gear (DEC-009). `Resolver.ResolveLink` replaces `LinkToID`; `/pactolus item <link>` shows
  the variant key. 6 new tests (38 total). MasterCraft is unaffected: it asks Auctionator by item ID and prefers its own
  per-version price book (`book.versions`) for gear it has seen, so Pactolus cannot change that number.
- 0.1.3 (2026-12-11): sanity guard (REQ-015, DEC-010: a current/live price below `guardPercent` (default 25) of Midas'
  fair price is replaced by the fair price; checkbox + slider; on by default), `/pactolus misses` (session only, capped
  at 300; Midas-not-ready is not counted as a miss), login greeting (REQ-016: on by default, checkbox, `/pactolus
  welcome [on|off]`, skipped after /reload, tells whether Auctionator offers `RegisterForDBUpdate` = Q-003 answer).
  47 tests. Per-caller stale threshold: declined by the user.
- 0.1.4 (2026-12-11): variant fallback (REQ-017, DEC-011: a variant whose Midas data is older than `variantStaleDays`
  (default 7) is answered with the any-suffix price when Midas saw the base item more recently; a variant nobody has is
  answered with the any-suffix price; checkbox + slider; counted in `/pactolus status`). Release packaging: in-game
  category "Auctions" as Auctionator declares it, `Media/Icon.tga` (128x128 32-bit TGA, validator-checked), LICENSE (MIT,
  goever), `## Author`, `## X-License`, listing pack in `docs/release/`. Greeting reworded to a plain status line.
  50 tests.
- 0.1.4 repository prep (2026-12-11): README, `.gitignore`, `.gitattributes`, `.editorconfig`, `.pkgmeta` ignore list,
  `tools/check_release.py` (version in .toc / Core.lua / CHANGELOG / tag, listed files, icon texture, package contents),
  GitHub Actions `CI` (tests, release checks, Forever static validation, packager dry run) and `Release` (checks, then
  tag, then packager GitHub release; CurseForge packages the same tag itself), `docs/RELEASING.md`, issue template.
- 0.1.4 beta 2 (2026-12-13): stand-in Auctionator API when Auctionator is not installed (REQ-018, DEC-012); exact Midas ages (DEC-013); quest items left out of `/pactolus misses`. Tag `v0.1.4-beta2`, version stays 0.1.4. 59 tests.
