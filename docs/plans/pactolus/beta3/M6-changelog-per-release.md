# M6: the changelog carries one release (REQ-024, DEC-019)

## Problem
`.pkgmeta` sends `CHANGELOG.md` whole as the changelog of every CurseForge file and GitHub release, so each file shows all
earlier releases too. CurseForge keeps a changelog per file, so the history is redundant there.

## Decision
1. `CHANGELOG.md` holds only the current release's notes (one `## <version> - ...` heading).
2. Earlier releases live in `docs/CHANGELOG-HISTORY.md` (not packaged: `docs` is ignored).
3. `tools/check_release.py` fails if `CHANGELOG.md` has more than one `##` heading, and names the archive.
4. `docs/RELEASING.md`: starting a release moves the previous section to the top of the history file, then writes the new one.
5. The README links to the history.

## Tests
`check_release.py` passes on the new layout and fails (checked by hand) on a two-heading changelog.

## Status
Implemented 2026-12-13. `CHANGELOG.md` is now the beta 3 section only; beta 2 and beta 1 moved verbatim to `docs/CHANGELOG-HISTORY.md`; `tools/check_release.py` failed on a two-section file (checked) and passes on the real one, also with `--tag v0.1.4-beta3`; `docs/RELEASING.md` step 1 rewritten.
