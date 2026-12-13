# Pactolus requirements

- Project/repository: `go-colin/Pactolus` on GitHub, branch `main` (WoW Forever addon `Pactolus`)
- Updated: 2026-12-13 (Claude, with Colin)
- Implementation matrix: [IMPLEMENTATION-MATRIX.md](IMPLEMENTATION-MATRIX.md)
- Original request: 2026-12-11 chat. "caller-scoped wrapper on Auctionator.API.v1 with callerID == \"Mastercraft\"", expanded to "a general midas - auctionator wrapper ... a 'default' mode where we wrap all auctionator price requests from other addons to Midas, and we can specifically choose which to allow passthru to auctionator ... Keep the auctionator fallback." Options screen requested. Workflow: wow-addon-dev Tier 3 ceremony; this file and the matrix are kept current per slice (see `AGENTS.md`).
- Goal: addons that ask Auctionator for prices (MasterCraft first; Syndicator/Baganator, OneForAll, ForeverFishing and any future caller) receive Midas prices instead, per caller selectable, with Auctionator as fallback.
- Scope boundaries: no edits to Auctionator, Midas, MasterCraft or any caller (MasterCraft is "All Rights Reserved"). Only public APIs of Auctionator (`Auctionator.API.v1`) and Midas (`MidasAPI`) are used. Auctionator's own UI/tooltips are not changed.

## Requirements

| ID | Required behavior or constraint | Origin and source | Priority | Targets | Observable acceptance criteria | State |
|---|---|---|---|---|---|---|
| REQ-001 | Wrap `Auctionator.API.v1` price, age and exactness lookups (`GetAuctionPriceByItemID/Link`, `GetAuctionAgeByItemID/Link`, `IsAuctionDataExactByItemID/Link`) so the answer depends on the `callerID` string. | User: "caller-scoped wrapper on Auctionator.API.v1 with callerID == \"Mastercraft\"" | 1 | forever | With Midas holding a price, a call as `"Mastercraft"` returns the Midas price; a call as a caller set to Auctionator returns Auctionator's value unchanged (Auctionator installed; without it every caller gets Midas, REQ-020). | active |
| REQ-002 | Default mode wraps every caller; any caller can be set to pass through to Auctionator. Callers are discovered at runtime from the `callerID` strings seen. | User: "a 'default' mode where we wrap all auctionator price requests ... and we can specifically choose which to allow passthru" | 1 | forever | A never-seen callerID gets Midas by default; setting it to Auctionator in options changes its next answer; the master switch off passes everything through. | active |
| REQ-003 | Default price metric is Midas "Current lowest" (`GetCurrentPrice`); per-caller override among Current / Fair / Live. | User: chose "Current lowest" | 2 | forever | Setting a caller to Fair returns `GetFairPrice`; Live uses `GetLivePrice().low`, else current. | active |
| REQ-004 | Auctionator stays the fallback: used when Midas has no price for the item, and by default when Midas data is stale. Global policy: Midas first / Midas unless stale (default) / Freshest wins; stale limit default 3 days. | User: "Keep the auctionator fallback"; chose "Midas unless stale" (default 3 days) | 1 | forever | No Midas price returns Auctionator's price; with policy "unless stale", Midas age greater than the limit and a strictly fresher Auctionator price returns Auctionator's. | active |
| REQ-005 | Everything that is not a price, age or exactness lookup passes through unchanged: Auctionator's own disenchant and vendor functions, shopping lists, searches, search-string conversion. Invalid-argument errors keep Auctionator's own messages. | Implementation: Midas has no equivalent for these | 2 | forever | Those functions are not replaced. Calls with bad arguments raise the original error. Disenchant values that addons build from material prices are ordinary price lookups and come from Midas (DEC-018). | active |
| REQ-006 | `RegisterForDBUpdate` callbacks of routed callers are also fired when Midas finishes a scan, import or server-price load, and when Pactolus options change (Midas `READY`: REQ-021). Callbacks are coalesced and error-trapped. | Implementation: MasterCraft clears its 60 s cache only on that callback | 2 | forever | After a Midas `SCAN_COMPLETE` a routed caller's callback runs once; a pass-through caller's does not. | active |
| REQ-007 | Options screen as a native Blizzard Settings category with the 11 settings (master switch, default source, price type, fallback policy and stale days, sanity guard and percent, variant fallback and days, stand-in, login message); plus a "Callers" subcategory listing known and seen callers with per-caller source and price choices. | User: "build an options screen" | 1 | forever | Category and subcategory appear under AddOns in the game's settings; changes apply immediately and persist across reload and restart. | active |
| REQ-008 | Gear links: a link whose item name differs from its base name (a random-suffix variant) or whose class is unknown passes through to Auctionator, because Auctionator keys such items per suffix and Midas resolves only the base item. Plain gear and non-gear route by item ID. | Implementation, from `Auctionator/Source/Utilities/DBKeyFromLink.lua` and Midas `API.lua` header | 2 | forever | A suffixed link returns Auctionator's value; a plain link returns Midas's. | superseded (DEC-009, REQ-022) |
| REQ-009 | Pactolus never replaces a function it did not find, never errors when Auctionator or Midas is absent, and passes everything through while Midas is not ready. | Implementation | 1 | forever | Loading with only Auctionator, only Midas (stand-in, REQ-018), or neither (no stand-in, REQ-020) raises no Lua error; Auctionator answers are unchanged while Midas is not ready. | active |
| REQ-010 | Diagnostics: `/pactolus status`, `/pactolus callers`, `/pactolus item <id or link>` showing both sources and each seen caller's decision. | Implementation (needed to verify a wrapper in game) | 2 | forever | Output shows which functions were wrapped, Midas readiness, per-caller counters, and per-item comparisons. | active |
| REQ-011 | Saved variable `PactolusDB` (account-wide) with defaults, validation and migration; a saved `false` is respected; the caller list is capped. | Baseline (options) | 2 | forever | Corrupt or out-of-range saved values are replaced by defaults; at most 64 callers are auto-recorded. | active |
| REQ-012 | Localization baseline: all addon-owned text through a catalog with a complete English fallback and a registration path for other locales. | Baseline (wow-addon-development section 4) | 3 | forever | No hard-coded UI strings outside `Locale.lua`; a missing key shows its key, never nil. Only enUS is shipped. | active |
| REQ-013 | Controller assessment for the options UI (see below). | Baseline | 3 | forever | Documented per element; hardware checks recorded as not run. | active |
| REQ-014 | Target Forever only, TOC `## Interface: 16001`; Lua 5.1 syntax; no Ace3 or other library dependency. | Context: installed Forever addons use 16001; user works on WoW Forever | 1 | forever | `validate-addon.mjs --target forever` passes; TOC lists every file. | active |
| REQ-015 | A freak low price must not reach callers: with the guard on, a Midas current/live price under `guardPercent` of its fair price is replaced by the fair price; the guard is a setting (default on, 25%, 10-90). | User: "Sanity guard" | 2 | forever | Current 100, fair 1000, guard 25%: the caller gets 1000; guard off: 100; fair metric: never changed. | active |
| REQ-016 | `/pactolus misses` lists the items (variants by key) Midas had no price for this session, most asked first, capped; a login greeting reports the state (and whether Auctionator offers `RegisterForDBUpdate`), friendly, default on, switchable. | User: "add misses"; "Q-003 startup notice ... humanized ... option to disable it (default on)" | 2 | forever | Greeting text differs per state and is hidden when off or after /reload; misses ignores Midas-not-ready. | active |
| REQ-017 | A suffix variant must not be priced from data that is long out of date: with the setting on, a variant whose Midas data is older than `variantStaleDays` (default 7) gets the any-suffix price when Midas saw the base item more recently; a variant nobody has gets the any-suffix price. | User: "setting for any-suffix price and stale variant data" | 2 | forever | Variant 10 days old, base today: base price; variant 3 days old: variant price; base older than variant: variant kept; setting off: variant kept. | active |
| REQ-018 | With no Auctionator installed, addons that need to see Auctionator before offering its prices must still see an `Auctionator.API.v1`, answered from Midas alone; nothing is created when any Auctionator exists. | User (0.1.4 beta 2): "auctionator isn't required at all" | 2 | forever | Auctionator absent, setting on: `Auctionator.API.v1` price/age/exact/RegisterForDBUpdate exist and return Midas answers or nil; setting off or Auctionator present: no stand-in; real Auctionator loading later takes over. | active |
| REQ-019 | Items that can never be listed at the auction house (quest, key, soulbound by item type) are not recorded as misses; price answers are unchanged. | User (0.1.4 beta 3): Hearthstone x26, quest and soulbound items in `/pactolus misses` | 3 | forever | Hearthstone, quest item, crafted BoP gear: lookups answered as before, absent from `/pactolus misses`; an ordinary item Midas lacks still listed. | active |
| REQ-020 | The stand-in exists only while Midas exists; each Midas/Auctionator combination has its own greeting and status line; without a real Auctionator every caller's effective source is Midas and the Callers page says so. | User (0.1.4 beta 3): disabling both gives the Midas-missing message | 3 | forever | Midas off: no stand-in; both off: "neither found" line; Auctionator off: Callers page shows Midas, source button disabled; saved overrides kept. | active |
| REQ-021 | Midas `READY` is relayed only to callers answered while Midas was not ready; real data changes (`SCAN_COMPLETE`, `IMPORT_COMPLETE`, `SERVER_PRICES_LOADED`) reach every routed caller. `/pactolus status` shows Midas' last scan date. | User (0.1.4 beta 3): "middle option is good for the just scanned relay" | 3 | forever | Caller answered while Midas warming gets the READY callback; others do not; scans reach all. | active |
| REQ-022 | A suffix-gear link is priced per variant even when Auctionator's key helper is absent or its item info is not loaded: the key is built from the link's own text, and the variant settings apply. | User (0.1.4 beta 3): tooltip shows the general price while `/pactolus item` shows the variant | 3 | forever | Standalone mode: Carnelian Loop of the Beast link answers the `gr:11972:of the Beast` price; unknown suffix falls back to any-suffix; ID-only callers keep the any-suffix price. | active |
| REQ-023 | `/pactolus status` shows per-reason counters and `/pactolus item` names the reason; documentation states how disenchant values trace to Midas. | User (0.1.4 beta 3): decision trace (B.5) and disenchant tracing | 3 | forever | Counters match the answers given; `/pactolus item` prints the reason; docs say what is and is not wrapped. | active |
| REQ-024 | `CHANGELOG.md` contains only the current release; earlier releases are kept in `docs/CHANGELOG-HISTORY.md`; the release check enforces it. | User (0.1.4 beta 3): CurseForge keeps a changelog per file | 3 | forever | `check_release.py` passes with one `##` section and fails with two. | active |
| REQ-025 | A bind-on-equip item the player owns as a bound copy (equipped or in a bag) is not listed by `/pactolus misses`; an unbound copy or an item the player does not own still is. Price answers are unchanged. | User (0.1.5): known limit of beta 4 | 2 | forever | Equip a bind-on-equip piece Midas has no price for, look at it in a tooltip that asks Pactolus: absent from `/pactolus misses`; an unbound one in the bags is listed. | active |

## Target and API evidence

| Target | Intended client/build/interface | Source commit and evidence | Related REQ IDs | Loading/access/runtime uncertainty |
|---|---|---|---|---|
| forever | Interface 16001; bundled snapshot `1.60.1.71139` | wow-ui-source `d9c22e32cb240afb82bb2ecefbb78ef935333f59`: `Settings.RegisterVerticalLayoutCategory`, `RegisterCanvasLayoutSubcategory`, `RegisterAddOnSetting`, `RegisterAddOnCategory`, `OpenToCategory` are declared in `Blizzard_Settings.lua` (fetched with `fetch-source.mjs`) | REQ-007 | Dropdown/slider/checkbox helpers come from `Blizzard_SettingControls`-style files not fetched; guarded by presence checks. In-game discovery not run. |
| forever | Auctionator v359 on the user's machine | Local files: `Source/API/v1/*.lua`, `Source_ModernAH/API/v1/RegisterForDBUpdate.lua` | REQ-001, REQ-005, REQ-006 | Auctionator's TOC tags its AH sources `cata, mists, mainline` / `vanilla, tbc, wrath`, with no `camelot` tag. Whether `RegisterForDBUpdate` is defined on Forever cannot be decided from files. `/pactolus status` reports it. |
| forever | Midas v1.4.3, `MidasAPI` v4 | Local `Midas/API.lua` header and getters. Getters take item IDs, links (resolved to the base item) and archive keys `gr:<id>:<suffix>`, as a number or the suffix text. Used: `GetCurrentPrice`, `GetFairPrice`, `GetLivePrice`, `GetMarketInfo`, `GetIntraday`, `GetLastScanTime`, `IsReady`, `RegisterCallback` | REQ-003, REQ-004, REQ-006, REQ-021, REQ-022 | Getters return nil before `READY`; handled by treating not-ready as pass-through. |
| forever | Callers: MasterCraft 2.4.2, Syndicator, OneForAll, ForeverFishing, Jettison, ItemTree | Local call sites (callerIDs `Mastercraft`, `Syndicator`, `OneForAll`, `ForeverFishing`, `Jettison`, `ItemTree`); Baganator makes no direct Auctionator calls and reads Syndicator's price source. MasterCraft and OneForAll ask by item ID only (so suffix gear shows the any-suffix price); Syndicator and ItemTree ask by link. MasterCraft prefers its own per-version price book for suffix gear and caches prices 60 s until a DB-update callback; OneForAll uses its own scan while it is under 3 days old | REQ-001, REQ-002, REQ-022 | A caller that cached the function reference before Pactolus loaded would bypass the wrapper. None found. |

## UI and accepted design

- Mock-up choice and source: declined; "Implement directly" (user, 2026-12-11)
- Accepted design: none (no mock-up)
- Relevant REQ IDs: REQ-007, REQ-012, REQ-013
- Layout, assets and states to preserve: native Blizzard Settings controls only; Callers page uses `UIPanelButtonTemplate` buttons and stock fonts
- Intended resolution/UI scale and interaction criteria: default UI scale; 10 caller rows per page with Prev/Next

## Options-menu integration and localization (baseline requirements)

- Options discovery: root category "Pactolus" under AddOns (vertical layout) with subcategory "Callers" (canvas). `/pactolus` opens it.
- Settings lifecycle: account-wide `PactolusDB`; defaults filled only where missing or invalid; changes apply immediately (value-changed callbacks and button handlers); stable internal keys `enabled, defaultMode, metric, policy, staleDays, guard, guardPercent, variantFallback, variantStaleDays, standalone, welcome, callers`.
- Locale architecture: `Locale.lua` holds the complete enUS base catalog (`ns.L`, missing key returns the key); `ns.RegisterLocale(locale, table)` for later locale files.
- Translation coverage: enUS complete. Other locales: none shipped, not translated, falling back to English. No linguistic review done.
- Acceptance REQ IDs: REQ-007, REQ-011, REQ-012

## Controller interaction assessment (required for UI changes)

| UI element or control group | Role | Controller path and visible cues | Target evidence / gaps | Acceptance or explicit user exclusion |
|---|---|---|---|---|
| Root settings controls (checkbox, dropdowns, slider) | interactive | Native Settings templates; reachable through the game's settings panel navigation | Native owner; no custom focus code | In-game controller check: not run |
| Callers page: source and price buttons, Prev/Next, Reset button | interactive | Stock `UIPanelButtonTemplate` buttons; focus relies on the game's cursor/virtual-cursor behavior for panels | Custom canvas page: focus order and activation not verified; no controller hints added | In-game controller check: not run (no hardware stated) |
| Callers page: names, counters, help text | decorative / passive | None | none | n/a |

- Input modes/devices to exercise: mouse and keyboard (user); controller only if the user has a device
- Bindings/settings to preserve: none touched

## Testing preference

- Route and source: pending; to be asked when the first in-game build is ready (Witchcraft in game on Windows, or UIForever simulator)
- Setup or fallback decision: pending
- Remaining real-client checks: all REQ acceptance rows that need the game (see matrix)
- Controller checks: not run

## Open questions and assumptions

| ID | Question or assumption | Related REQ IDs | Impact / independent work available | Resolution and source |
|---|---|---|---|---|
| Q-001 | Midas variants of suffixed gear (`gr:<id>:<suffix>` keys) could be routed too, by mapping Auctionator's suffix indexes. | REQ-008 | Resolved in 0.1.2 (DEC-009): variants are routed by their `gr:` key. | resolved |
| Q-002 | Should callers that already read Midas themselves (ItemTree, Jettison) default to pass-through? | REQ-002 | None blocking; they are routed by default like all callers. | pending (user may toggle per caller) |
| Q-003 | Does Auctionator define `RegisterForDBUpdate` on Forever? | REQ-006 | Wrapper is conditional; callbacks fall back to the 60 s caches of callers. | pending in-game `/pactolus status` |
| Q-004 | Testing route: Witchcraft or UIForever. | all | Static and offline tests proceed. | pending |
| Q-005 | Other locales. | REQ-012 | English only for now. | pending |

## Decisions and scope changes

| ID / date | Source | Decision or change | Affected REQ IDs | Consequence / successor / checks to repeat |
|---|---|---|---|---|
| DEC-001 / 2026-12-11 | User | Addon name **Pactolus**, folder `Pactolus`, saved variable `PactolusDB`, slash `/pactolus` | all | Replaces the working name MCtoMidasBridge |
| DEC-002 / 2026-12-11 | User | Default metric: Current lowest | REQ-003 | |
| DEC-003 / 2026-12-11 | User | Default fallback policy: Midas unless stale, 3 days | REQ-004 | |
| DEC-004 / 2026-12-11 | User | Implement the options screen directly, no mock-up | REQ-007 | |
| DEC-005 / 2026-12-11 | Implementation | "Unless stale" switches to Auctionator only when Midas is older than the limit **and** Auctionator's price has a known age strictly lower than Midas's. Otherwise a still-older Auctionator price would replace a fresher Midas one. | REQ-004 | Literal reading would use any Auctionator price once Midas is stale. |
| DEC-006 / 2026-12-11 | Implementation | v1 passed suffixed or unclassifiable gear links through to Auctionator. | REQ-008 | Superseded by DEC-009 for suffixed gear; unclassifiable links still pass through. |
| DEC-007 / 2026-12-11 | Implementation | Age answers follow Auctionator's contract: whole days, nil when older than 21 days. | REQ-001 | |
| DEC-008 / 2026-12-11 | Implementation | Callers page is paginated (10 rows) rather than a scroll list, to avoid unverified scroll templates. | REQ-007 | |
| DEC-009 / 2026-12-11 | User request | Suffixed gear links are priced per variant: the key comes from Auctionator's own `Utilities.DBKeyFromLink` (what its API uses), Midas is asked `gr:<id>:<suffix>`, a variant without Midas data falls back to Auctionator's by-link price. By-ID calls keep answering for the base item. | REQ-008 | Needs in-game check that `DBKeyFromLink` answers synchronously for cached items. |
| DEC-010 / 2026-12-11 | User request | Guard threshold default 25% of fair; guard applies to the current and live metrics only. | REQ-015 | Tune after in-game use. |
| DEC-011 / 2026-12-11 | User request | Any-suffix fallback uses the same metric as the variant, applies only to variant links, and is a floor (cheapest of all suffixes), so it never replaces a fresh variant price. Default on, 7 days. | REQ-017 | Check against real listings in game. |
| DEC-012 / 2026-12-13 | User request | Stand-in `Auctionator.API.v1` (`Standalone.lua`) holds only the functions Pactolus wraps; they answer nil/false and the wrappers supply Midas answers. Default on, `standalone` setting, takes effect after /reload. Suffix gear without Auctionator: see DEC-017. | REQ-018 | Re-check in game with Auctionator disabled: MasterCraft, OneForAll, Syndicator options stay enabled. |
| DEC-013 / 2026-12-13 | User report | Midas ages refine the calendar-day age with the exact time of the item's newest scan (`GetIntraday`, `GetLivePrice`), so hours-old data reads 0 days; Auctionator's contract (whole days, nil above 21) is kept. | REQ-001, REQ-004 | |
| DEC-014 / 2026-12-13 | User request | Never-listed classification (quest/key class, bind type outside None/On Equip/On Use, Auctionator's own rule) only keeps items out of the miss list; answers are not short-circuited (saving is microseconds; a skipped lookup could hide a real price). | REQ-019 | Flip to skipping lookups if profiling in game shows a cost. |
| DEC-015 / 2026-12-13 | User request | Stand-in requires Midas; effective caller source is Midas when no real Auctionator exists (saved choice kept). | REQ-020 | |
| DEC-016 / 2026-12-13 | User request | READY relays only to callers answered with reason `midasdown`; other Midas data events relay to all routed callers. | REQ-021 | Callbacks carry no date; ages already use Midas scan times. |
| DEC-017 / 2026-12-13 | User request | Without Auctionator's helper, the variant key is `gr:<id>:<suffix text>` from the link's name (Auctionator's own derivation on Forever is name-based; its table is All Rights Reserved and not copied). ID-only callers (MasterCraft, OneForAll) keep the any-suffix price. | REQ-022 | English suffix names only; bonus-ID derivation would need a data table. |
| DEC-018 / 2026-12-13 | User request | Disenchant values built from material prices already trace through Pactolus; only Auctionator's `GetDisenchantPriceBy*` / `GetVendorPriceBy*` stay unwrapped (no mounted addon calls them). | REQ-023 | Per-caller counting of unwrapped calls deferred. |
| DEC-019 / 2026-12-13 | User request | One release per `CHANGELOG.md`; history archived under `docs/`. | REQ-024 | |
| DEC-021 / 2026-12-13 | User request | Bound owned copies are found by scanning equipped slots and bags (`C_Item.IsBound` on an `ItemLocation`) when `ns.MissList` is built, never on a price lookup; a bound copy hides the item ID from the list even if another unbound copy exists. Bank and guild bank are not scanned. | REQ-025 | A per-item way to know a link's bound state does not exist; hiding on any bound copy is the cheap, predictable rule. Bank scan rejected as not needed. |
| DEC-022 / 2026-12-13 | User | Release policy: tags only for releases and betas; a release pushes its tag with the commit; only `-alpha*` / `-beta*` tags are pre-releases and a full release is set as Latest by the workflow. Colin treats the in-game checks as done by his basic testing (Midas and Auctionator toggled on and off, no errors); no per-row evidence was recorded. | all | Rows stay "owner tested, not recorded", not `verified`. |
| DEC-020 / 2026-12-13 | User request | Claude Code workflow: `AGENTS.md` chooses Tier 1, 2 or 3 per task; Tier 3 keeps this file and the matrix current per slice. The target is always Forever. `docs/HANDOFF.md` is replaced by the matrix resume checkpoint and removed. | all | |

## Completion criteria

Every active REQ has an implemented matrix row and evidence. Acceptance that needs the game (Settings discovery, persistence across restart, MasterCraft showing Midas prices, `/pactolus status` on Forever, controller checks) requires a real-client run by the user or a connected-client test and stays "not run" until then.
