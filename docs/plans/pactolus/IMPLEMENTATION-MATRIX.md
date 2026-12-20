# Pactolus implementation matrix

- Requirements: [REQUIREMENTS.md](REQUIREMENTS.md)
- Integration owner: Claude (single agent)
- Updated: 2026-12-16
- Evidence directory: `tests/` (offline harness); in-game evidence none yet
- Upkeep: Tier 3 (see `AGENTS.md`): update rows, validation evidence and the resume checkpoint after every slice and before handoff

## Implementation coverage

| Row | REQ IDs | Target(s) | Slice / observable result | Dependencies / order | Owner | Implementation files | Status | Validation IDs / remaining work |
|---|---|---|---|---|---|---|---|---|
| IMP-001 | REQ-001, 002, 003, 004, 005, 008, 009, 011 | forever | S01: a routed `callerID` gets the Midas price/age/exactness by the chosen metric and policy; Auctionator is the fallback; everything else passes through | none | Claude | `Core.lua`, `Resolver.lua`, `Wrapper.lua` | implemented | V-001, V-002; V-010 (in game) |
| IMP-002 | REQ-006 | forever | S02: Midas scan/import/server events and setting changes fire the `RegisterForDBUpdate` callbacks of routed callers, coalesced and trapped | IMP-001 | Claude | `Wrapper.lua` | implemented | V-002; V-011 and Q-003 (in game) |
| IMP-003 | REQ-007, 011 | forever | S03: native Settings category (13 settings, REQ-007) and Callers canvas subcategory with per-caller source/price cycling, paging, reset | IMP-001 | Claude | `Options.lua` | implemented | V-002 (stub smoke only); V-012 (in game) |
| IMP-004 | REQ-010 | forever | S04: `/pactolus`, `callers`, `status`, `item`, `misses`, `welcome`, `on`, `off` | IMP-001, IMP-003 | Claude | `Commands.lua` | implemented | V-002; V-013 (in game) |
| IMP-005 | REQ-012 | forever | S05: complete enUS catalog, fallback, locale registration | none | Claude | `Locale.lua` | implemented | V-002; translations: none shipped |
| IMP-006 | REQ-013 | forever | S06: controller assessment recorded; stock controls only | IMP-003 | Claude | `docs/plans/pactolus/REQUIREMENTS.md` | implemented (assessment only) | V-014 (not run) |
| IMP-007 | REQ-014 | forever | S07: TOC, load order, optional deps | none | Claude | `Pactolus.toc` | implemented | V-001; V-015 (in game) |
| IMP-008 | REQ-018 | forever | S08: stand-in `Auctionator.API.v1` when no Auctionator is installed; setting; status line | IMP-001, IMP-002 | Claude | `Standalone.lua`, `Wrapper.lua`, `Core.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `Pactolus.toc` | implemented | V-002; V-021 (in game, Auctionator disabled) |
| IMP-009 | REQ-019 | forever | S09: never-listed classifier; miss recording and list filter | IMP-008 | Claude | `Resolver.lua`, `Core.lua`, `Commands.lua` | implemented | V-002; `beta3/M1-never-listed-items.md`; V-016 (in game) |
| IMP-010 | REQ-020 | forever | S10: stand-in needs Midas; combination messages; Callers page without Auctionator | IMP-008 | Claude | `Standalone.lua`, `Core.lua`, `Commands.lua`, `Options.lua`, `Locale.lua` | implemented | V-002; `beta3/M2-standalone-coherence.md`; V-017 (in game) |
| IMP-011 | REQ-021 | forever | S11: READY relayed to callers answered while Midas warmed; last scan in status | IMP-010 | Claude | `Wrapper.lua`, `Core.lua`, `Commands.lua` | implemented | V-002; `beta3/M3-update-relay.md`; V-018 (in game) |
| IMP-012 | REQ-022 | forever | S12: variant key from link text without Auctionator's helper | IMP-008 | Claude | `Resolver.lua` | implemented | V-002; `beta3/M4-suffix-gear.md`; V-019 (in game) |
| IMP-013 | REQ-023 | forever | S13: reason counters and per-item reason; disenchant wording | IMP-012 | Claude | `Resolver.lua`, `Wrapper.lua`, `Commands.lua`, `Locale.lua`, docs | implemented | V-002; `beta3/M5-decision-trace-and-disenchant.md`; V-020 (in game) |
| IMP-014 | REQ-024 | forever | S14: one-release changelog and archive; release check | none | Claude | `CHANGELOG.md`, `docs/CHANGELOG-HISTORY.md`, `tools/check_release.py`, `docs/RELEASING.md` | implemented | V-005; `beta3/M6-changelog-per-release.md` |
| IMP-015 | REQ-015 | forever | S15: sanity guard in `Resolver.Decide`; checkbox and slider; status line | IMP-001, IMP-003 | Claude | `Resolver.lua`, `Options.lua`, `Locale.lua`, `Commands.lua` | implemented | V-002; V-010 (in game) |
| IMP-016 | REQ-016 | forever | S16: `/pactolus misses` and the login greeting | IMP-001, IMP-004 | Claude | `Core.lua`, `Commands.lua`, `Locale.lua` | implemented | V-002; V-013 (in game) |
| IMP-017 | REQ-017 | forever | S17: any-suffix fallback for stale or missing variant data; checkbox and slider; status line | IMP-001, IMP-003 | Claude | `Resolver.lua`, `Options.lua`, `Locale.lua`, `Commands.lua` | implemented | V-002; V-019 (in game) |

| IMP-018 | REQ-025 | forever | S18: bound owned copies of bind-on-equip items stay out of `/pactolus misses` (equipment and bag scan when the list is built) | IMP-009 | Claude | `Resolver.lua`, `Core.lua`, `tests/run.lua`, `README.md`, `docs/release/CURSEFORGE.md` | implemented | V-022 (offline, not run here); V-023 (in game) |
| IMP-019 | REQ-026 | forever | S19: lazy Midas age in `Resolver.Decide` | IMP-001 | Claude | `Resolver.lua`, `tests/run.lua` | implemented | V-024 (offline); V-025 (in game) |
| IMP-020 | REQ-027 | forever | S20: de-duplicated, capped update listeners in `Wrapper.lua` | IMP-002 | Claude | `Wrapper.lua`, `tests/run.lua` | implemented | V-024 (offline); V-025 (in game) |
| IMP-021 | REQ-028, REQ-029, REQ-030 | forever | S21: Quick Scan relay, quick sell, upper guard | IMP-001 | Claude | `Wrapper.lua`, `Resolver.lua`, `Core.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `tests/run.lua` | implemented | V-026 (offline); V-027 (in game) |
| IMP-022 | REQ-031, REQ-032 | forever | S22: caller labels; login server-price relay | IMP-011 | Claude | `Core.lua`, `Options.lua`, `Wrapper.lua`, `Locale.lua`, `tests/run.lua` | implemented | V-026 (offline); V-027 (in game) |
| IMP-023 | REQ-033, REQ-034, REQ-035 | forever | S23: `CallerModule/` registry, schema 2, ForeverFishing AH cut and native page, detected-caller listing | IMP-003 | Claude | `CallerModule/*`, `Core.lua`, `Wrapper.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `Pactolus.toc`, `tools/check_release.py`, `tests/run.lua` | implemented | V-028 (offline); V-029 (in game) |
| IMP-024 | REQ-036 | forever | S24: caller attribution from the stack; live redraw of the Callers page | IMP-023 | Claude | `Core.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `tests/run.lua` | implemented | V-030 (offline); V-031 (in game) |
| IMP-025 | REQ-015, REQ-030 | forever | S25: guards set as percent below / above fair, saved values converted (DEC-030) | IMP-023 | Claude | `Core.lua`, `Resolver.lua`, `Options.lua`, `Commands.lua`, `Locale.lua`, `tests/run.lua` | implemented | V-032 (offline); V-033 (in game) |

Statuses: `planned`, `in progress`, `implemented`, `verified`, `blocked`, `deferred`, `superseded`. `Implemented` does not mean acceptance passed; `verified` requires evidence for that row's criteria and selected targets. No row is `verified`: nothing has run in the game. A row stays `implemented` until its V rows pass in game; a code change that affects what a pass proved sets that V row to `stale`.

## Validation evidence

| ID | REQ IDs / slice | Target and observed build | Mode | Exact addon revision / dirty-state reference | Procedure / fixture and expected result | Observed result / evidence path | Status |
|---|---|---|---|---|---|---|---|
| V-001 | REQ-014 / S07 | forever (pinned snapshot, no client) | static | HEAD 3f016c2 plus uncommitted beta 3 tree, 2026-12-13 | `node validate-addon.mjs . --target forever` (WoWAddonAPIAgents commit 0d58e8409aadf48038880777c04cec17e40efd01, as in CI) | 1 TOC, 7 references, 1 TGA texture, no findings | stale (tree changed for 0.1.5; CI reruns the validator) |
| V-002 | REQ-001-007, 009-011, 013, 015-023 / S01-S17 | none (stubbed Lua 5.1 via lupa) | static / offline unit | HEAD 3f016c2 plus uncommitted beta 3 tree, 2026-12-13 | `python3 tests/run_tests.py`: stubbed Auctionator, Midas, Settings and frames. Routing, pass-through, fallback, policies, metrics, exact ages, links and suffix variants, guard, misses and never-listed items, greeting per Midas/Auctionator combination, stand-in, READY relay, decision counters, callbacks, saved-variable repair, caps, options and Callers page, slash commands, global-write trap, mutation checks recorded in `beta3/` | 68 passed, 0 failed. Stubs follow Auctionator 359 and Midas 1.4.3 source; they do not prove the real objects behave the same. | stale (Core.lua, Resolver.lua and tests changed for 0.1.5; see V-022) |
| V-003 | REQ-007 / S03 | forever | design/visual comparison | n/a | no mock-up requested | n/a (user chose to implement directly) | not applicable |
| V-004 | REQ-007 / S03 | forever | simulator | n/a | UIForever or Witchcraft round not chosen yet | not run | not run |
| V-005 | REQ-014, 024 / S14 | none | static | same tree | `python3 tools/check_release.py --tag v0.1.4-beta4` (run on the beta 3 tree before the rename; not re-run after it, no Python on this machine); also run on a changelog with two `##` sections (must fail) | passes on the real tree; fails on the two-section file | stale (version and changelog changed for 0.1.5; CI reruns it with `--tag v0.1.5`) |
| V-010 | REQ-001, 002, 015 / S01, S15 | forever, build unknown | in-game | n/a | With Midas scanned: `/pactolus item <id>` shows both sources; open MasterCraft with "Prices from: Auctionator first" and confirm its price equals the Midas value. Set Mastercraft to Auctionator on the Callers page; the price changes back | not run | not run |
| V-011 | REQ-006 / S02 | forever, build unknown | in-game | n/a | `/pactolus status` lists `RegisterForDBUpdate` as wrapped (or "not found", see Q-003); after a Midas scan MasterCraft refreshes without waiting 60 s | not run | not run |
| V-012 | REQ-007, 011 / S03 | forever, build unknown | in-game | n/a | Pactolus and Callers appear under Settings > AddOns; each control changes behavior; values survive `/reload` and a full restart; opening in combat is refused | not run | not run |
| V-013 | REQ-010, 016 / S04, S16 | forever, build unknown | in-game | n/a | `/pactolus status`, `item` and `misses` output is readable and correct; the login line matches the state | not run | not run |
| V-014 | REQ-013 / S06 | forever | in-game (controller) | n/a | Callers page reachable and operable with a controller | not run (no device stated) | not run |
| V-015 | REQ-014 / S07 | forever 16001 | in-game | n/a | Addon loads with no Lua errors (BugSack) with: all three present; Midas absent; Auctionator absent; both absent | not run | not run |
| V-016 | REQ-019 / S09 | forever, build unknown | in-game | n/a | Hover Hearthstone, a quest item and crafted bind-on-pickup gear, then an ordinary item Midas lacks: `/pactolus misses` lists only the last | not run | not run |
| V-017 | REQ-020 / S10 | forever, build unknown | in-game | n/a | Disable Midas, then Auctionator, then both: login line and `/pactolus status` match; Callers page with no Auctionator shows "Midas (only source)" with the button disabled | not run | not run |
| V-018 | REQ-021 / S11 | forever, build unknown | in-game | n/a | At login, addons that stamp the time of the last update (OneForAll, MasterCraft) show no "just scanned" from Midas loading; after a real Midas scan they refresh; `/pactolus status` shows the last scan date | not run | not run |
| V-019 | REQ-017, 022 / S12, S17 | forever, build unknown | in-game | n/a | `/pactolus item <Carnelian Loop of the Beast link>` shows the variant key and price, with and without Auctionator; Syndicator's tooltip shows the variant price; MasterCraft and OneForAll show the any-suffix price (by-ID callers) | not run | not run |
| V-020 | REQ-023 / S13 | forever, build unknown | in-game | n/a | `/pactolus status` counters grow with use and match `/pactolus item` reasons; a disenchant value in MasterCraft equals its materials' Midas prices after the cut | not run | not run |
| V-021 | REQ-018 / S08 | forever, build unknown | in-game | n/a | With Auctionator disabled: MasterCraft, OneForAll and Syndicator keep their Auctionator options and show Midas prices; enabling Auctionator and reloading restores the fallback | not run | not run |

| V-022 | REQ-025 / S18 | none (stubbed Lua 5.1 via lupa) | offline unit | tree after the 0.1.5 prep (uncommitted, on f1f0285) | `python3 -I tests/run_tests.py`: two new tests (bound owned copy hidden, unbound and unowned listed; lookups never scan; missing item APIs keep the item) | not run here (no Python on this machine); CI runs it on the push. Mutation check not run for the same reason | not run |
| V-023 | REQ-025 / S18 | forever, build unknown | in-game | n/a | Equip a bind-on-equip piece Midas has no price for and hover it in a tooltip that asks Pactolus: `/pactolus misses` does not list it; an unbound copy in the bags does | owner basic testing only, nothing recorded for this row | not run |
| V-024 | REQ-026, REQ-027 / S19, S20 | none (stubbed Lua 5.1 via lupa) | offline unit | uncommitted tree on 83d77d9 | `python -I tests/run_tests.py`: 74 passed, 0 failed (4 new tests). Mutation checks: eager age restored -> 2 tests fail; dedupe removed -> 1 fails; per-caller cap removed -> 1 fails; all restored. `check_release.py` passed | passed | not applicable |
| V-025 | REQ-026, REQ-027 / S19, S20 | forever, build unknown | in-game | n/a | Prices, ages and the update relay behave as before in MasterCraft, Syndicator and ForeverFishing; `/pactolus status` listener count does not grow when a window is reopened | not run | not run |
| V-026 | REQ-028 to REQ-032 / S21, S22 | none (stubbed Lua 5.1 via lupa) | offline unit | 0.1.6 alpha 2 tree | `python -I tests/run_tests.py`: 83 passed, 0 failed; `check_release.py --tag v0.1.6-alpha2` passed; new behavior mutation-checked | pass | 2026-12-16 |
| V-027 | REQ-028 to REQ-032 / S21, S22 | forever, build unknown | in-game | n/a | Quick Scan refreshes MasterCraft or OneForAll; quick sell and upper guard per `/pactolus item`; Callers labels; no false scan time at login; suffix gear on a non-English client | not run | not run |
| V-028 | REQ-033 to REQ-035 / S23 | none (stubbed Lua 5.1 via lupa) | offline unit | 0.1.6 alpha 3 tree (on 614c380) | `python -I tests/run_tests.py`: 91 passed, 0 failed; `check_release.py` passed. Six mutations (cut ignored, default on, no targeted refresh, no cut on pass-through, all known callers listed, reset skips modules) each fail tests; restored | pass | 2026-12-16 |
| V-029 | REQ-033 to REQ-035 / S23 | forever, build unknown | in-game | n/a | Acceptance list in `caller-modules/M1-caller-modules.md` | not run | not run |
| V-030 | REQ-036 / S24 | none (stubbed Lua 5.1 via lupa) | offline unit | 0.1.6 alpha 4 tree (on 103d259) | `python -I tests/run_tests.py`: 93 passed, 0 failed; `check_release.py` passed | pass | 2026-12-16 |
| V-031 | REQ-036 / S24 | forever, build unknown | in-game | n/a | `/pactolus status` names the addon for a caller whose ID differs; `debugstack` output form on Forever is assumed | not run | not run |
| V-032 | REQ-015, REQ-030 / S25 | none (stubbed Lua 5.1 via lupa) | offline unit | beta 1 prep tree on 8cc266a, uncommitted | `python -I tests/run_tests.py`: 93 passed, 0 failed; 4 mutations (both comparisons, both conversions) each failed a test; `check_release.py --tag v0.1.6-beta1` passed | pass | 2026-12-16 |
| V-033 | REQ-015, REQ-030 / S25 | forever, build unknown | in-game | n/a | Sliders read -N% and +N%; a saved 10% low guard shows as -90%; a price guards once it is further from fair than the slider | not run | not run |

Owner testing note (2026-12-13, DEC-022): Colin reports basic in-game use of beta 4 with Midas and Auctionator each toggled on and off, no Lua errors and nothing unexpected. No per-row evidence was recorded, so V-010 to V-021 keep the status "not run" and no IMP row is `verified`.

Validation statuses: `pass`, `fail`, `not run`, `not applicable` (with reason), `stale`.

## Blocked, deferred or replaced work

| REQ / row IDs | State | Cause or scope decision / source | Next action and owner | Effect on delivery |
|---|---|---|---|---|
| REQ-008 | superseded | DEC-009, REQ-022 | none | none |
| Auctionator's own tooltip lines | out of scope | A wrapper cannot change text Auctionator draws itself | none | OneForAll's Auctionator-drawn tooltip lines still show Auctionator prices |
| Suffix gear for callers that ask by item ID (MasterCraft, OneForAll) | out of scope | They never pass a link, so only the any-suffix price can be answered; fixing it means editing those addons (DEC-017) | none | Their tooltips show the cheapest variant; Syndicator and ItemTree get variant prices |
| Suffix names in other languages | deferred | Variant keys without Auctionator come from English suffix text (DEC-017); a bonus-ID mapping needs a data table that cannot be copied | Revisit if a non-English client needs it / Colin | Other languages fall back to the any-suffix price |
| Other price sources (TSM, RECrystallize, Oribos) | deferred | Scope decision 2026-12-13: later, not now | Colin | none |
| Per-caller stale threshold | declined | User, 0.1.3 | none | none |

## Resume checkpoint

- Updated by / at: Claude, 2026-12-20 (alpha 2)
- Repository / branch: `go-colin/Pactolus`, `main`
- Exact HEAD revision: 01de860 (`v0.1.7-alpha1`) plus the 0.1.7 alpha 2 release commit (`v0.1.7-alpha2`)
- Working tree: clean once the `v0.1.7-alpha1` release commit is made (the untracked `docs/plans/pactolus/v0.2.0/` plan is not part of it)
- Current slice: none; 0.1.7 alpha 1 holds lighter lookups, `/pactolus misses scan`, the cheapest units average price, the AH-close refresh and the ForeverFishing cut badge
- Next executable action: Colin tests alpha 2 in game (the badge on the fishing bar, misses scan, cheapest units average, AH-close refresh); earlier unrun rows V-025 to V-033 still apply
- Last verified state: 97 offline tests pass (suite audited and consolidated from 102 on 2026-12-20) and `check_release.py --tag v0.1.7-alpha2` passes; in game: not run
- Open questions / blockers: Q-002 (Midas-native callers default), Q-003 answered (DEC-025), Q-004 (testing route), Q-005 (locales)
- Decisions to retain: DEC-001 to DEC-030 (REQUIREMENTS.md)
- Testing choice: pending (Witchcraft vs UIForever); ask when in-game testing starts
- Controller assessment: REQ-013 recorded; stock controls; hardware not run
- Options/localization: REQ-007, 011, 012 implemented; enUS only; no linguistic review; in-game menu discovery and persistence not run
- Read next: `AGENTS.md`, REQUIREMENTS.md (Decisions, Open questions), `caller-modules/M1-caller-modules.md`, `CallerModule/`, `Wrapper.lua`, `tests/run.lua`

## Coverage reconciliation

- Requirements missing matrix rows: none (REQ-001 to REQ-036; REQ-008 superseded by REQ-022)
- Implemented requirements awaiting acceptance: every active REQ (in-game checks V-010 to V-021, V-023, V-025, V-027, V-029 and V-031; the owner's basic testing is noted but not recorded per row)
- Unresolved target-specific gaps: forever: Q-003; suffix gear for by-ID callers (out of scope, see above)
- Remaining requested work: none beyond in-game acceptance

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
- 0.1.4 beta 4 (2026-12-13; developed as "beta 3", renamed because the beta3 tag was already a packaging test on origin): never-listed items out of the misses list (REQ-019, DEC-014); stand-in needs Midas, per-combination messages, Callers page without Auctionator (REQ-020, DEC-015); READY relayed only to callers answered while Midas was warming, last scan in status (REQ-021, DEC-016); suffix variants priced from the link name without Auctionator's helper (REQ-022, DEC-017); decision trace and disenchant wording (REQ-023, DEC-018); one-release changelog (REQ-024, DEC-019). Plans in `beta3/`. 68 tests; not run in game, not tagged.
- 0.1.5 (2026-12-13, first full release, prepared and uncommitted): bound owned bind-on-equip items out of `/pactolus misses` (REQ-025, DEC-021, S18; 2 new tests, 70 expected, not run here); aggregate changelog of beta 1 to 4; beta 4's section moved to `docs/CHANGELOG-HISTORY.md`; release policy DEC-022 (tags only on releases and pushed with the commit; plain tags are Latest, `-alpha*`/`-beta*` are pre-releases, enforced by a new step in `release.yml`); CurseForge project renamed "Pactolus - Midas Price Bridge for Auctionator-Based Addons".
- 2026-12-13 project setup: `AGENTS.md`, `CLAUDE.md`, `.claude/` (plugin and three skills); documentation audit: `docs/HANDOFF.md` removed, requirements and matrix reconciled with the code (IMP-015 to IMP-017 added, V-rows refreshed, blocked and replaced work rewritten), stale test names and comments fixed.
- 0.1.6 alpha 1 (2026-12-16, prepared, uncommitted, tag `v0.1.6-alpha1` pre-release for testing): lazy Midas age (REQ-026, DEC-023, S19) and de-duplicated, capped update listeners (REQ-027, DEC-024, S20); rejected: stubs for unwrapped Auctionator functions and a supplied `RegisterForDBUpdate` (DEC-025, Q-003 answered). 74 tests pass offline (V-024); in game: not run (V-025).
- 0.1.6 alpha 2 (2026-12-16): Quick Scan relay, quick sell price, opt-in upper guard, caller labels, login server-price relay (REQ-028 to REQ-032, DEC-026, DEC-027, S21, S22). 83 tests pass offline; in game: not run.
- 0.1.6 alpha 3 (2026-12-16): caller modules and the ForeverFishing AH cut (REQ-033 to REQ-035, DEC-028, S23); aborted or failed full and price scans are no longer relayed. 91 tests pass offline; in game: not run (V-029).
- 0.1.6 alpha 4 (2026-12-16): caller attribution and live Callers page (REQ-036, DEC-029, S24). 93 tests pass offline; in game: not run (V-031).
- 0.1.6 beta 1 (2026-12-16, released as pre-release `v0.1.6-beta1`): aggregate changelog of alphas 1 to 4; documentation brought up to date; offline test suite audited and tightened.
- 0.1.6 beta 1 fix (2026-12-16): guards reworded and reworked as percent below / above fair (DEC-030, S25). 93 tests pass offline; in game: not run (V-033).
- 0.1.6 beta 1 fix (2026-12-16): the live price choice skips a reading Midas marks as overtaken (`current = false`). 93 tests pass offline; in game: not run (V-033).
- 0.1.7 alpha 1 (2026-12-20): lighter price lookups (cheap stale check, no guards for age and exact lookups; no price cache), `/pactolus misses scan` (Midas `RequestScan("quick", ids)`), price choice "Cheapest units average" (`depth`, `depthUnits` setting, Midas `GetDepth`), plus the AH_CLOSED refresh and the ForeverFishing cut badge (15% neutral option). Colin approved all three on 2026-12-20 (scan "may be moot" since Midas is the provider; tested anyway). 101 tests pass offline; in game: not run.
- 0.1.7 alpha 2 (2026-12-20): the ForeverFishing badge moves from the journal to the fishing bar (`ForeverFishingBar`, attached at its `InitializeUI`, at login and once 3 s later) and takes the bar's frame strata; test suite audited: weak or duplicate tests merged (102 to 97 tests, assertions kept), a never-listed-item test made able to fail. 97 tests pass offline; in game: not run.
