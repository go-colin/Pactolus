# Pactolus

A WoW Forever (interface 16001) addon. It wraps `Auctionator.API.v1` so other addons that read Auctionator prices
(MasterCraft, Syndicator/Baganator, OneForAll, ForeverFishing ...) get **Midas** prices, chosen per calling addon
(`callerID`). Auctionator is the fallback when present; without it Pactolus stands in for its API. Midas is required,
Auctionator is optional. One job, done well: nothing outside it.

## Envelope

- In: answering `GetAuctionPrice*`, `GetAuctionAge*`, `IsAuctionDataExact*` (by ID and by link) and relaying Midas data
  changes to `RegisterForDBUpdate` callbacks; the per-caller source and price choice; explaining its own decisions.
- Out: Auctionator's other functions (disenchant, vendor, shopping lists, search), other addons' tooltips or UI, other
  price sources (TSM, RECrystallize, Oribos: later), anything that edits another addon.
- Unsure whether something fits: use the `pactolus-scope` skill before building.

## Rules

- Other addons (Auctionator, Midas, MasterCraft, Syndicator, Baganator, OneForAll, ItemTree) are read-only evidence.
  Never edit them. Auctionator and MasterCraft are "All Rights Reserved": never copy their code or data tables.
- `.env.prod` holds the CurseForge token. Never read, print or pass it to a command; `tools/curseforge.py` loads it.
- Never write to the game's installed `AddOns\Pactolus` copy. The user installs from releases.
- The user commits, tags and pushes. Read-only git: `git --no-optional-locks log|diff|show|status|tag -l|ls-remote`.
  The one write allowed: `git add` of the release files during release prep, and only when the user asks for it.
- Tags exist only for releases (including betas). Never create a tag for a test or a checkpoint. A release tag is
  annotated (`git tag -a`) and always travels with its commit: the hand-off gives one push that sends both
  (`git push origin main v<version>`), and a tag that exists locally but not on origin is a release that did not
  happen. Preferred route: Actions > Release > Run workflow, which tags on origin; then `git fetch --tags`.
- Only `-alpha*` and `-beta*` tags are pre-releases. A plain `v<version>` tag is a full release and must end up as
  GitHub's Latest without a manual step (the Release workflow enforces it).
- All user-visible text lives in `Locale.lua`. Globals written: `SLASH_PACTOLUS1`, `PactolusDB` (and the stand-in
  `Auctionator`). Tests enforce both. Never create or reassign a Blizzard-owned global (`SlashCmdList` etc.): only add
  keys to it (taint).
- The target is always `forever` (interface 16001). There is no client-target decision.
- Say what is verified: offline tests only. In-game acceptance belongs to the user: report "not run in game".
- Do not caveat the owner's plans for limits he has not stated.

## Workflow tiers (plugin `wow-addon-dev`)

Pick the lightest tier that fits, state it in one line, and stay in it. If the work grows, move up a tier.

| Tier | When | Do |
|---|---|---|
| 1 | Isolated fix or small tweak, intent clear | Task notes only. Test first. No unrelated rewrites; keep settings and locale keys stable. |
| 2 | Bounded feature inside one system (e.g. one setting, one reason code) | Short inline checklist (what, settings key, locale keys, tests). Options and localization are part of the work. Ask about a mock-up only for new UI. |
| 3 | Several files or systems, a port, or work spanning sessions | Keep `REQUIREMENTS.md` and `IMPLEMENTATION-MATRIX.md` current: stable `REQ-`/`DEC-`/`IMP-`/`V-` IDs, vertical slices in dependency order. After each slice update its rows, validation evidence (mark a V row `stale` when a later change invalidates it) and the resume checkpoint; also before any hand-off. Plans for a release go in `docs/plans/pactolus/<release>/`. |

All tiers: keep design review, offline tests, the validator and in-game results separate. List unperformed checks as
"not run". A passing offline test never fills an in-game row.

## Map

| Path | Role |
|---|---|
| `Pactolus.toc` | Load order: Locale, Core, CallerModule, Resolver, Standalone, Wrapper, Options, Commands. Every `.lua` must be listed. |
| `Core.lua` | Namespace, `ns.DEFAULTS` and `InitDB` sanitising, caller registry, `ns.Route`, misses, event hub |
| `CallerModule/` | `Registry.lua` (module settings and price rules), `Default.lua` (known addons), one file per addon with rules |
| `Resolver.lua` | `R.Decide` (source, price, age, reason), Midas and Auctionator reads, `ResolveLink`, `NeverListed` |
| `Standalone.lua` | Stand-in `Auctionator.API.v1` (only with Midas present and no Auctionator) |
| `Wrapper.lua` | Wraps the 7 API functions; relays Midas events to routed callers |
| `Options.lua`, `Commands.lua`, `Locale.lua` | Settings and Callers pages; slash commands and login greeting; all text |
| `tests/` | `run.lua` (offline world) via `run_tests.py` (needs `lupa`) |
| `tools/` | `check_release.py`; `curseforge.py` (CurseForge packaging trigger) |

## Docs: read when needed

- `docs/plans/pactolus/REQUIREMENTS.md`: REQ, DEC, Q rows. `IMPLEMENTATION-MATRIX.md`: status per slice.
  `beta3/`: milestone plans (problem, evidence, decision, tests, acceptance).
- `docs/RELEASING.md`: release steps and CurseForge/GitHub setup. `docs/release/CURSEFORGE.md`: CurseForge page copy.
- `README.md`: user-facing overview. `CHANGELOG.md`: current release only; older in `docs/CHANGELOG-HISTORY.md`.
- The matrix's resume checkpoint (repo revision, uncommitted changes, next action, open questions) is the hand-off.
  On resume, compare it with `git --no-optional-locks status` before trusting it.

## Commands

```
python3 -I tests/run_tests.py           # offline suite (pip install lupa); same as CI
python3 -I tools/check_release.py [--tag vX.Y.Z[-betaN]]
```

## Tooling

Plugin `wow-addon-dev` (marketplace `wow-addon-api-agents`, enabled in `.claude/settings.json`): skills
`wow-addon-development`, `wow-client-targets` (target `forever`). CI runs its `validate-addon.mjs --target forever`.
Project skills in `.claude/skills/`: `pactolus-scope` (should we, and the plan), `pactolus-change` (implement and verify),
`pactolus-release` (version, changelog, hand-off).
