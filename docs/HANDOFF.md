# Pactolus: session handoff

Written 2026-12-13 for a new Claude session. Everything here comes from the working session of 2026-12-10 to 2026-12-13 and from
reading the repository on disk on 2026-12-13. Where something is unverified, it says so.

## 1. One-paragraph summary

Pactolus is a WoW Forever (interface 16001) addon by Colin (CurseForge author "goever", GitHub `go-colin`). It wraps
`Auctionator.API.v1` so that other addons that read Auctionator prices (MasterCraft first; also Syndicator/Baganator,
OneForAll, others) are answered with **Midas** prices instead, decided per calling addon, with Auctionator kept as the
fallback. Version **0.1.4** is built, tested offline (50 tests), installed in game, has an icon, an in-game "Auctions"
category, MIT license, a README, CI and a gated release workflow, and a GitHub repository. A beta tag `v0.1.4-beta1` exists
in the local repo. What remains is mostly release follow-through and in-game acceptance (section 9).

## 2. Where things live

| Thing | Location | Notes |
|---|---|---|
| Source repository (source of truth) | `D:\dev\WoW Addons\Pactolus` | Connected folder `D:\dev\WoW Addons`. Remote `https://github.com/go-colin/Pactolus.git`, branch `main`. |
| Installed copy (what the game loads) | `E:\Games\World of Warcraft\_forever_\Interface\AddOns\Pactolus` | Connected folder `...\AddOns`. As of 2026-12-11 it still held dev files (`tests`, `docs`, `.pkgmeta`); harmless, not in the `.toc`. Removing them needs `device_request_delete_permission`. |
| Cloud working copy | `/mnt/user-data/outputs/Pactolus/` | **Stale**: lacks the user's later edits and the `.github` folder. A new session should stage from the device, not trust this. Persists only up to about 30 days. |
| Other cloud files | `/mnt/user-data/outputs/release/` (zips), `make_compare_image.py`, `MasterCraft pricing with Pactolus.png` | The image is also at `D:\dev\WoW Addons\Pactolus\screenshot\`. The script that made it exists only in the cloud outputs. |
| Other addons (read-only for us) | same AddOns folder: `Auctionator`, `Midas`, `Mastercraft`, `Syndicator`, `Baganator`, `OneForAll` | Never edit these. MasterCraft's license is "All Rights Reserved. Free to use, not to copy". |

Tooling facts that cost time before:

- Files reach the Windows machine only through `device_commit_files` (Windows paths with backslashes). `.github\...` is a
  **protected path**: remote tools cannot write it. Hand those files over as a zip (that is how the workflows got there).
- Overwriting a file that already exists on the device needs `device_stage_files` first to get its `mtimeMs`, then
  `device_commit_files` with `expectedMtimeMs`.
- `device_bash` is a Linux VM; the repo is at `$HOME/mnt/WoW Addons/Pactolus`. Do **not** run git there: deletion is blocked,
  so git leaves `.lock` files. Read `.git` files with `cat` if you need state. Deleting needs `device_request_delete_permission`.
- When writing Python or Lua through a shell heredoc, check that `\u2212`-style escapes arrive as you meant (they arrived as
  literal characters once). A nested `\'` inside a single-quoted Python string once killed a whole edit script; write the
  script to a file with a quoted heredoc (`<<'EOF'`).
- The user's preference: do not assume limits on his plans and then caveat or correct for them; he found that pedantic.
  Response style set in his preferences: Context, Diagnosis, Optimized code or pattern, Next step; technically concise.

## 3. What Pactolus does (scope)

In scope: answering other addons' **price, age and "is exact" lookups** on `Auctionator.API.v1` with Midas data, per caller
ID, with Auctionator fallback. Out of scope and deliberately untouched: disenchant, vendor, shopping lists, search,
anything outside `API.v1`; any change to other addons' files; anything with secure or protected frames.

Wrapped functions: `GetAuctionPriceByItemID/Link`, `GetAuctionAgeByItemID/Link`, `IsAuctionDataExactByItemID/Link`, and
`RegisterForDBUpdate` (a relay so callers refresh when Midas data changes). Every call takes a `callerID` (for example
`"Mastercraft"`); the caller registry records who has called.

### Settings (Settings > AddOns > Pactolus; 10 settings plus a Callers page)

| Setting key | Default | Meaning |
|---|---|---|
| `enabled` | true | Master switch |
| `defaultMode` | `"midas"` | Default for callers: Midas, or pass through to Auctionator. Per caller override on the Callers page |
| `metric` | `"current"` | Midas price type: current lowest, fair market, live |
| `policy` | `"unlessStale"` | `unlessStale` (Midas unless older than limit AND Auctionator is fresher), `midasFirst`, `freshest` |
| `staleDays` | 3 (1 to 30) | The stale limit |
| `guard` / `guardPercent` | true / 25 (10 to 90) | Sanity guard: a Midas current/live price below that percent of fair is replaced by the fair price |
| `variantFallback` / `variantStaleDays` | true / 7 (1 to 30) | Random-suffix gear: variant price from Midas older than the limit, and base item seen more recently, gives the any-suffix price; a variant nobody has also gets the any-suffix price |
| `welcome` | true | One-line status message at login, 6 s after `PLAYER_LOGIN`, skipped after `/reload` |

Saved variable: `PactolusDB` (repaired by `sanitize` in `Core.lua`; a saved `false` is kept).
Slash commands (`/pactolus`): none or `options` (settings), `callers`, `status`, `item <id|link>`, `misses [clear]`,
`welcome [on|off]`, `on|off`, otherwise help. The per-caller stale threshold was **explicitly declined** by the user.

### Files (load order in `Pactolus.toc`)

`Locale.lua` (strings), `Core.lua` (`ns.version`, `DEFAULTS`, sanitize, caller registry, `ns.Route`, miss list, counters
`ns.guardHits`, `ns.variantHits`), `Resolver.lua` (`R.Decide`, `R.ResolveLink`, `R.MidasPrice/MidasAge`,
`R.AuctionatorPrice/Age`), `Wrapper.lua` (wrapping, stats, update relay), `Options.lua` (Settings category and Callers
canvas), `Commands.lua` (slash commands, `ns.ShowWelcome`). `R.Decide(item, metric, needAge)` returns
`source, price, age, reason`; reasons: `midas`, `guard`, `anysuffix`, `nomidas`, `midasdown`, `stale`, `fresher`, `none`.

## 4. Facts about the other addons (verified by reading their code)

- **Auctionator on Forever:** gear is keyed `gr:<itemID>:<suffixIndex>`. `Auctionator.Utilities.DBKeyFromLink(link, cb)` returns
  `{ "gr:id:n", basicKey }` for variants or `{ basicKey }` for plain items (synchronous when item info is cached).
  `Auctionator.Database:GetFirstPrice(dbKeys)` tries the variant key, then the base key. Its TOC declares
  `## Category-enUS: Auctions` (plus translations) and `## IconTexture` pointing at a 128x128 TGA.
- **Midas 1.4.1 (MIT):** `MidasAPI` getters accept item IDs, links (resolved to the BASE item) and raw archive keys
  `gr:<id>:<suffix>`. Suffix list: 34 = "of the Hierophant", 36 = "of the Beast". Used: `GetCurrentPrice`, `GetFairPrice`,
  `GetLivePrice`, `GetMarketInfo` (has `lastSeen`), `IsReady`, `RegisterCallback`. Midas holds a price until the item is seen
  again, so a rarely listed variant can show a very old price. That is what the variant fallback addresses.
- **MasterCraft:** `ns.CostFor` goes to `ns.Price`, then `AuctionatorRead`, then `GetAuctionPriceByItemID("Mastercraft", id)`
  (**by ID only, never by link**). Its own "Prices from" setting (Mastercraft first, Auctionator first, Newest) picks the winner.
  It keeps its own per-version price book (`book.versions`), filled passively from AH results, and prefers it for suffix gear.
  So "Auction (23h old)" in its UI is MasterCraft's own book, not Auctionator; Pactolus cannot change that number.
  It caches prices for 60 s, cleared by a `RegisterForDBUpdate` callback.
- **OneForAll:** uses its own AH scan while it is under 3 days old, whatever its pricing setting says; after that it asks
  Auctionator (so Pactolus sees it).

### The taint bug (do not repeat)

Assigning a Blizzard global from addon code, even `_G.SlashCmdList = _G.SlashCmdList or {}`, taints it. `/ginvite` is an ordinary
non-secure slash command in this client, and Blizzard's `ImportAllListsToHash` reads `SlashCmdList`, so `Invite()` was blocked
("Execution tainted by Pactolus while reading global SlashCmdList"). The fix only adds a key to the existing table:
`_G.SLASH_PACTOLUS1 = "/pactolus"` and `_G.SlashCmdList["PACTOLUS"] = handle` behind a `type(...) == "table"` check. A test traps every
global write except `SLASH_PACTOLUS1` and `PactolusDB`. **Never create or reassign a Blizzard global.**

## 5. Decisions and requirements

- Name chosen: **Pactolus** (working name was MCtoMidasBridge). Chosen at the start via questions: default price "Current lowest";
  fallback "Midas unless stale"; "Implement directly" (no UI mock-up gate).
- Planning docs (Tier 3 workflow): `docs/plans/pactolus/REQUIREMENTS.md` (REQ-001 to REQ-017, Q-001 resolved, DEC-006 to DEC-011) and
  `docs/plans/pactolus/IMPLEMENTATION-MATRIX.md` (change log through 0.1.4 and the repo prep). Keep both updated per slice.
- Added at the user's request after the first build: suffix-variant support, sanity guard, `/pactolus misses`, descriptive login
  status message (explicitly **not** a "Hello!" greeting), the variant any-suffix fallback.
- Q-003 (does Auctionator on Forever have `RegisterForDBUpdate`?) is answered at runtime: the login message uses the
  `NO_UPDATES` state if it does not. Which state the user actually sees was not recorded.
- Price semantics settled: a Midas variant price (3g 79s for Carnelian Loop "of the Beast", key `gr:11972:36`) is correct by design;
  the lower "any suffix" price (48s) is the cheapest of all variants. The fallback only substitutes when variant data is old.

## 6. Tests, CI and release

Offline tests: `pip install "lupa>=2.0"`, then from the repo root `python3 -I tests/run_tests.py` (Lua 5.1 via lupa, stubbed WoW API,
Auctionator, Midas and Settings; 50 tests at 0.1.4; includes the global-write trap and mutation checks).
`python3 -I tools/check_release.py [--tag v0.1.4-beta1]` checks the version in the `.toc`, `Core.lua` and the top `CHANGELOG.md` heading,
that the `.toc` lists exactly the root Lua files, the icon texture (valid TGA), `.pkgmeta`, and that nothing but addon files would ship.
Static validator: `validate-addon.mjs --target forever` from WoWAddonAPIAgents (pinned commit `0d58e8409aadf48038880777c04cec17e40efd01` in CI).

GitHub Actions (`.github/workflows`): `ci.yml` (tests and checks, validator, packager dry run with `-d`, uploads the zip as an artifact)
and `release.yml` (Run workflow on `main` with an optional `prerelease` input such as `beta1`; or push a `v*` tag; reruns the tests and checks,
creates the tag only if they pass, then builds with `BigWigsMods/packager@v2` and makes the GitHub release using `GH_API_TOKEN`).
`.github/dependabot.yml` (monthly actions updates) has already produced PRs; the device copy of `ci.yml` shows some actions bumped to `@v7`.
Release steps are in `docs/RELEASING.md`. The `.pkgmeta` ignore list keeps `tests`, `tools`, `docs`, dotfiles, `README.md` and `screenshot` out of the zip.
Verified locally on the final tree: the real BigWigs packager builds a clean Forever zip (`Pactolus-v0.1.4-beta1-forever.zip` style name;
it writes CRLF line endings, harmless), and tags containing `beta` or `alpha` become Beta or Alpha files, plain tags become Release.
**The Actions workflows themselves have never been observed running** (they passed `actionlint`; the underlying scripts pass locally).

CurseForge: Automatic Packaging was to be set to "packager will package any new tagged commits it sees when code is published". Category:
**Auction & Economy** (flat list; Auctionator is not a parent); in-game category: **Auctions**. Listing copy, description, summary, changelog and
icon brief: `docs/release/CURSEFORGE.md`. Summary line: "Makes every addon that reads Auctionator prices use your Midas prices instead,
with Auctionator as the automatic fallback." Relations recommendation: Auctionator and Midas both **Required**, provided each has a WoW Forever
file (Midas's page showed only a Classic Era file when checked; a Forever file is unverified); keep `## OptionalDeps` in the `.toc`
(a hard `## Dependencies` would stop it loading with a load error instead of the friendly status message).

## 7. Icon and assets

Gold metallic coin with a tapering teal river and gold flecks (Pactolus lore: the river that carried gold out of Lydia, where Midas washed off the
golden touch). Generator `docs/release/icon/make_icon.py` (cairocffi + Pillow; four detail tiers) writes PNGs at 1024/512/256/128/64/32/16, an SVG, a
review sheet, and `Media/Icon.tga` (128x128, 32-bit, uncompressed). TOC: `## IconTexture: Interface\AddOns\Pactolus\Media\Icon.tga`. CurseForge logo:
the 512 PNG. The user confirmed the icon and the Auctions category look right in game. `screenshot/MasterCraft pricing with Pactolus.png` is a
before/after composite for the listing (before: Auctionator prices; after: Midas through Pactolus).

## 8. State as read from disk on 2026-12-13

- Local repo: branch `main`, commits "Initial commit", "Update .pkgmeta", then a fast-forward pull; remote `origin` is `go-colin/Pactolus`.
  Remote branches include two Dependabot branches (checkout, setup-python). A **local tag `v0.1.4-beta1` exists**; I did not verify that it was pushed,
  that the Release workflow ran, or that a CurseForge file exists.
- Differences from what the session produced (the user's own edits; check they are intended):
  - `LICENSE` now reads "Copyright (c) 2026 Colin Johnson" (the session wrote "goever"; the `.toc` still says `## Author: goever`).
  - `.gitignore` was replaced by GitHub's Lua template, which **dropped** `.release/`, `__pycache__/`, `*.pyc`, `.venv/`, editor and OS entries
    (it keeps `*.zip`). Restore those lines so packager output and bytecode cannot be committed.
  - `.pkgmeta` gained `- screenshot` under `ignore:`.
  - `ci.yml` has Dependabot version bumps.
- `tools/check_release.py` is present and should still pass (its "would be packaged" check treats `screenshot` as ignored via `.pkgmeta`).

## 9. Open items and sensible next steps

1. **Confirm the release state:** was `v0.1.4-beta1` pushed; did CI and Release run green; is there a Beta file on CurseForge with game version WoW Forever.
   If the Release workflow fails on first run, the likely spots are the `GH_API_TOKEN` handling in the packager step and the tag push step.
2. **OneForAll check:** its scan was 42 h old at 15:00 on 2026-12-11, so it should have passed 72 h by the evening of 2026-12-12 if nobody scanned.
   Then verify its "cheap upgrade" auction prices against Midas, and that `/pactolus callers` lists OneForAll.
3. **In-game acceptance still not formally signed off** (matrix V-010 to V-015): Settings pages and persistence across restart, `/ginvite` working after the
   taint fix (the user's last report on it predates the fix), which Q-003 branch the welcome message takes, the variant fallback on real listings.
4. **CurseForge fields:** Relations (check for Forever files first), the exact AI-disclosure option (the addon was AI-assisted; Auctionator shows "AI Not Used"), source and
   issue links to `go-colin/Pactolus`, and decide the LICENSE name mismatch.
5. **Repo hygiene:** restore the `.gitignore` lines, optionally add the screenshot generator to `tools/`, and remove the stale dev files from the AddOns copy.
6. A deploy helper (copy only runtime files to the AddOns folder) would remove the manual step; not built.
7. Not built and not promised: anything beyond price, age and "is exact" lookups.

## 10. Skills and tools used

Claude skills: **none of the generic skills (docx, pptx, xlsx, pdf, frontend design, ui-ux) were used.** The development ran on the
**`wow-addon-dev` plugin v3.0.2** from the `wow-addon-api-agents` marketplace (repository https://github.com/JBurlison/WoWAddonAPIAgents, MIT, installed from the
user's "wowaddonapiagents" request with a Forever client target):

- `wow-addon-development`: the Tier 3 scope workflow, `REQUIREMENTS.md` and `IMPLEMENTATION-MATRIX.md` planning and resume checkpoints, the options and
  localization baseline, the mock-up gate (answered "Implement directly"), and `scripts/validate-addon.mjs --target forever`. **Confirmed used.**
- `wow-client-targets`: the Forever target (interface 16001, `_forever_` folder). Used for the Forever target; the validator flag is the confirmed link.
- Available and relevant but not confirmed as loaded in this session: `wow-curseforge-packaging` (packaging and `.pkgmeta`; I read the BigWigs packager source and ran it
  directly instead), `wow-api-settings-system` (the Settings API behind `Options.lua`), `wow-addon-structure`, `wow-lua-api`, `wow-api-lua-environment`, `wow-macro-commands`
  (slash commands). Load these by name in a new session when touching those areas; the plugin also ships a `wow-addon` agent and `rules/AGENTS.md`.

Other tools: `lupa` (Lua 5.1 in Python) for tests; `cairocffi` and Pillow for the icon and the comparison image; `actionlint`; the BigWigs packager
(`github.com/BigWigsMods/packager`) cloned to test packaging; WebSearch for CurseForge category, logo and packager facts. Memory file `/areas/pactolus-addon.md` holds a short version
of the decisions.

## 11. To restart a session quickly

1. Stage from `D:\dev\WoW Addons\Pactolus` (not the cloud copy). Read this file, `README.md`, `docs/plans/pactolus/REQUIREMENTS.md`, `docs/RELEASING.md`.
2. Re-install the plugin from the repository above if `~/.claude/plugins` is gone, and load the `wow-addon-development` skill; keep working in Tier 3.
3. `pip install "lupa>=2.0"`; run `python3 -I tests/run_tests.py` and `python3 -I tools/check_release.py` before and after any change.
4. Any code change: add or update tests first, keep the global-write trap passing, bump the version in three places for a release, and write the change to the matrix.
5. Deliver runtime files to the AddOns folder only with `device_commit_files`, and tell the user to `/reload`.
