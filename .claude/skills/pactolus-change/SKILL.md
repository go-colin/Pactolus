---
name: pactolus-change
description: Implement and verify a change in the Pactolus addon (Lua code, settings, slash commands, locale text, tests). Use whenever editing Pactolus source, adding a setting or command, changing how a lookup is answered, or fixing a bug there, and before reporting any Pactolus change as done.
---

# Pactolus change

Read the plan row or milestone doc first (`docs/plans/pactolus/`); if there is none and the change is not a bug fix,
run `pactolus-scope`. Work in the repo, never in the game's installed copy. No git writes.

## Build
1. **Test first** in `tests/run.lua` (`boot`, `W.mData` Midas, `W.aData` Auctionator, `W.items` item info, `runTimers`,
   `fireEvent`). Cover the failure the change fixes and the neighbours it could break (Auctionator absent, Midas not
   ready, unlisted item).
2. **Change the code.** Decision logic lives in `Resolver.Decide`; routing in `Core.lua` (`ns.Route`,
   `CallerSettings`); wrapping and relay in `Wrapper.lua`. Keep each file's role (see `AGENTS.md` map).
3. **Text** goes in `Locale.lua` only. A test fails on literal strings in `Options.lua` and `Commands.lua`.
4. **New setting:** `ns.DEFAULTS` and the sanitising in `InitDB` (`Core.lua`), a control in `Options.lua`, `OPT_*` text
   and tip in `Locale.lua`, and the settings count/key list in the options test. Add a `/pactolus status` line if it
   changes what the user can observe.
5. **New decision reason:** add it to `ns.REASONS`, a `REASON_*` locale line, and a counter assertion.
6. **New Lua file:** list it in `Pactolus.toc` (load order matters) and in `FILES` at the top of `tests/run.lua`.
   A rule or setting for one addon only goes in its own `CallerModule/` file (see `Registry.lua`), never in `Resolver`.
7. No new globals (the write-trap test fails). No `pcall`-swallowed errors that hide a bug; guard only calls into
   other addons and the game.

## Verify (all of it, before saying done)
- `python3 -I tests/run_tests.py` passes (CI form; in the device VM drop `-I`).
- **Mutation check:** disable the new behavior, confirm the new test fails, restore it. A test that cannot fail proves nothing.
- `python3 -I tools/check_release.py` passes (new top-level files may need `.pkgmeta` ignore).
- User-visible change: update `README.md` and `docs/release/CURSEFORGE.md`; plan Status and the matrix row.
  `CHANGELOG.md` is written at release time (`pactolus-release`).

## Tier 3 upkeep (after each slice, before hand-off)
In `IMPLEMENTATION-MATRIX.md`: set the `IMP-` row status; record each check run in a `V-` row with its result and the
exact tree it ran on; set any earlier `V-` row this change invalidates to `stale`; refresh the resume checkpoint (repo
revision, uncommitted files, last verified state, next action, open questions). Update `REQUIREMENTS.md` if a
requirement or decision changed. Tier 1 and 2: task notes only.

## Report
What changed and why, the checks run, what is not verified (say "not run in game"), and the in-game steps that
would confirm it (for example `/pactolus item <link>`, `/pactolus status`, `/pactolus misses`).
