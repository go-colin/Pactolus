---
name: pactolus-release
description: Prepare a Pactolus release or beta (version bump, CHANGELOG, CurseForge copy, release checks, hand-off). Use when the user says release, tag, beta, bump the version, update the changelog or CurseForge description, or asks what is left before shipping. Never commits, tags or pushes.
---

# Pactolus release

The user commits, tags and pushes. You prepare the tree and say exactly what to run. Never read `.env.prod`.
Details of the pipeline: `docs/RELEASING.md`. Read it when something fails or setup is in question.

## Prepare
1. **Preconditions:** `python3 -I tests/run_tests.py` and `python3 -I tools/check_release.py` pass, and the matrix is
   current (rows, `V-` evidence, resume checkpoint match the tree).
2. **Version, three places, identical:** `## Version:` in `Pactolus.toc`, `ns.version` in `Core.lua`, and the one
   `## <version>` heading in `CHANGELOG.md`. A beta keeps `0.1.4` there; only the tag and heading suffix change
   (`## 0.1.4 - beta 4`, tag `v0.1.4-beta4`).
3. **Changelog = this release only.** Move the previous section, verbatim, to the top of `docs/CHANGELOG-HISTORY.md`
   (below its introduction), then write the new one: a one-line summary, then Added / Changed / Fixed / Known limits.
   Player-facing wording, one line per item, no internals. CurseForge keeps each file's changelog, so no history here.
   Known limits must be true now: re-read them against the code.
4. **Page copy:** if user-visible behavior changed, update `README.md` and `docs/release/CURSEFORGE.md`. The
   CurseForge description and relations cannot be automated; tell the user to paste the description and to check
   Relations (Midas required, Auctionator optional).
5. **Records:** add a line to the matrix change log in `docs/plans/pactolus/IMPLEMENTATION-MATRIX.md`; set shipped
   `IMP-` rows to `implemented` (`verified` only with in-game evidence); list unrun in-game checks as "not run".
6. Check that the tag is new: `git --no-optional-locks tag -l` and `ls-remote --tags origin`; a published tag is never
   reused (CurseForge already made a file for it).
7. `python3 -I tools/check_release.py --tag v<version>[-betaN]` passes.

## Hand over
Give the user: the summary of what ships, the commit message, the tag (`v0.1.4-betaN`), and the unverified in-game
checks. After the tag, the Release workflow packages it and its `curseforge` job triggers CurseForge; if CurseForge
missed it, `python3 tools/curseforge.py package` (reads `.env.prod`, prints only the HTTP status).
