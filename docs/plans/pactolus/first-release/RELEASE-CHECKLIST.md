# First full release: checklist, gap assessment and draft changelog

Status: decided and prepared, not committed or tagged. Version **0.1.5** (Colin, 2026-12-13); extra gap **A**
(bound bind-on-equip items out of `/pactolus misses`, REQ-025) is built; Colin treats the in-game checks as done by his
basic testing (DEC-022). The changelog below is now `CHANGELOG.md`, with the gap-A fix added and its known limit
reworded (only a bank-only bound copy is not recognised). Written 2026-12-13 against HEAD f1f0285 (`v0.1.4-beta4`).

## Gap assessment (what "satisfied" means here)

| Gap | State | Evidence | Needed for the release |
|---|---|---|---|
| Old `v0.1.4-beta3` tag on 3f016c2 (a packaging test) | closed | beta 3 work shipped as `v0.1.4-beta4` (f1f0285); the old tag stays as history, never moved | nothing |
| Stale matrix checkpoint | open (docs only) | still says HEAD 3f016c2 and "beta 3, not tagged" | refresh at release prep (item 7) |
| Offline suite | not run on this machine | no Python here (only the Windows Store stub); last pass 68/68 on the beta 3 tree, and beta 4 changed no code | CI runs it on the push; run `python3 -I tests/run_tests.py` locally if you have Python |
| In-game acceptance V-010 to V-021, Q-003 | not run, no evidence recorded | matrix: every V row "not run" | your call (item 5): run the pass on the beta 4 install, or ship with those rows "not run" |
| Q-002 (Midas-native callers), Q-004 (test route), Q-005 (locales) | open, none blocking | REQUIREMENTS.md | none; enUS only is stated in the page copy |
| Uncommitted change | one file | `docs/release/CURSEFORGE.md` gains the AI-use disclaimer (yours) | goes into the release commit |

Honest read: the code is complete against every active REQ and unchanged since beta 4; what is missing is in-game
evidence, which only you can produce. I am confident about the offline state, not about in-game behavior.

## Checklist

1. **Decide the version.** Current is `0.1.4`. `0.1.5` is the next patch; `0.1.15` is also valid semver but skips
   ten. Tag `v<version>` (no suffix) is a full release. The version goes in three places (`.toc`, `Core.lua`,
   `CHANGELOG.md` heading).
2. **Pick the one extra gap** (see below), or none. Scope-gate it first; code only after your yes.
3. **Policy and workflow** (done in this tree, uncommitted): tags only on release; the hand-off pushes commit and tag
   together; workflow sets Latest for full releases and Pre-release only for `-alpha*` / `-beta*`.
4. **Changelog**: move the beta 4 section to the top of `docs/CHANGELOG-HISTORY.md`, replace `CHANGELOG.md` with the
   aggregate below (heading = the version, no "beta").
5. **In-game pass** (you): `/pactolus status` and `item` on a real item, MasterCraft price equals Midas (V-010),
   `/pactolus status` shows whether `RegisterForDBUpdate` is wrapped (V-011 and Q-003), a suffix gear link (V-019),
   Auctionator disabled (V-021). Record each result in the matrix; leave unrun ones "not run".
6. **Page copy**: README and `docs/release/CURSEFORGE.md` match the changelog (the disclaimer edit is already there).
7. **Matrix**: refresh the resume checkpoint (revision, uncommitted files, next action), set shipped `IMP-` rows,
   add the change-log line.
8. **Checks**: `python3 -I tests/run_tests.py`, `python3 -I tools/check_release.py --tag v<version>`; CI green on `main`.
9. **Tag check**: `git --no-optional-locks tag -l` and `ls-remote --tags origin` show `v<version>` is new.
10. **Stage** (I do it when you ask): `git add` of the release files only.
11. **Commit, tag, push in one go** (you), all three blocks, nothing skipped:
    `git commit`, then `git tag -a v<version> -m "Pactolus <version>"`, then `git push origin main v<version>`.
    Or push the commit and run Actions > Release > Run workflow (leave "prerelease" empty), then `git fetch --tags`.
12. **After the run**: GitHub release shows **Latest** (not Pre-release); CurseForge file is "Release" for
    "WoW Forever"; paste the new description; check Relations (Midas required, Auctionator optional).

## Candidates for the one extra gap (scope-gated, none built)

- **A. Equipped bind-on-equip items stay out of `/pactolus misses`** (known limit today). Bounded, inside the
  envelope (it explains Pactolus's own list), testable offline. Recommended.
- **B. Midas's login load no longer counts as a price change for every addon** (known limit). Touches the relay
  (REQ-021); riskier without in-game evidence.
- **C. Suffix names in other languages** (deferred in the matrix; needs a data table that cannot be copied). Not now.

## Draft changelog (aggregate of beta 1 to beta 4; heading takes the chosen version)

```
## <version>

Pactolus answers other addons' Auctionator price requests with Midas prices, per addon, and works with or without Auctionator.

### Added
- Routes `Auctionator.API.v1` price, age and "is exact" lookups by the calling addon. MasterCraft, Syndicator (and so Baganator), OneForAll, ForeverFishing and any other caller get Midas prices by default; any addon can be switched back to Auctionator.
- Works without Auctionator installed: Pactolus then offers an Auctionator-compatible price service backed by Midas, so those addons keep their Auctionator options. It appears only when Midas is installed; a setting turns it off (takes effect after /reload).
- Price choice: current lowest (default), fair market or live price. Fallback rule: Midas unless its data is out of date (3 days by default) and Auctionator's is newer; "always Midas" and "newest data wins" are also available.
- Random-suffix gear ("of the Beast") is priced per variant, with or without Auctionator. When a variant's data is old (7 days by default) or missing, the cheapest price across suffixes is used.
- Sanity guard: a freak low price (under 25% of the fair price by default) is replaced by the fair price. Adjustable or off.
- Addons are told when Midas prices change, so MasterCraft and others refresh without waiting.
- Settings page (Settings > AddOns > Pactolus) with a Callers page: choose price source and price type per addon.
- `/pactolus status` (how many answers each rule gave this session, when Midas last scanned), `/pactolus item <id or link>` (compare Auctionator and Midas, with the rule behind each answer), `/pactolus misses`, `/pactolus on|off`, `/pactolus welcome [on|off]`.
- A one-line login message for each case: both addons, Midas only, Auctionator only, neither. Can be turned off.
- Listed under Auctions in the in-game AddOns list, with its own icon.

### Changed
- Ages are counted from the exact time Midas last scanned an item, so data from a few hours ago reads 0 days instead of "1 day" just after midnight.
- Without Auctionator every addon gets Midas; the Callers page says so and your saved choices come back with Auctionator.
- When Midas finishes loading, only the addons answered before it was ready are told to refresh, so addons that stamp the time of the last update no longer show "just scanned" at every login. Scans, imports and server prices still tell every addon.

### Fixed
- `/pactolus misses` no longer lists items that can never be sold at the auction house: Hearthstone, quest items, keys and soulbound items (by item type). Their prices are still answered when asked.

### Known limits
- Suffix names are matched in English, the language Midas stores them in. On other client languages a variant falls back to the any-suffix price.
- MasterCraft and OneForAll ask for gear by item ID, so their tooltips show the any-suffix price (the cheapest variant). Syndicator and ItemTree ask by link and get variant prices.
- Disenchant values that an addon works out from material prices (MasterCraft does) already use Midas. Auctionator's own disenchant, vendor, shopping-list and search functions are not changed.
- Midas loading its server prices at login still counts as a price change for every addon.
- An item that became soulbound in your bags (a bind-on-equip piece you equipped) cannot be recognised from its ID, so it can still appear in `/pactolus misses`.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house, and labels every price that comes through the Auctionator API "Auctionator", even when it is Midas data.
- Made for WoW Forever (interface 16001).
```

## CurseForge project name

Search on CurseForge matches the project name and its short summary, so a descriptive name helps. Suggested name:
**Pactolus - Midas Prices for Auctionator Addons** (or "Pactolus - Midas Price Bridge for Auctionator"). Keep the
addon's own `## Title` as `Pactolus`. I could not check CurseForge's name length limit or whether a rename changes
the project URL; check the Settings page before you save, and put "Midas" and "Auctionator" in the short summary too.
