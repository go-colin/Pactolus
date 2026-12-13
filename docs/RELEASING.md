# Releasing Pactolus

A release is a git tag `v<version>`. CurseForge's automatic packaging builds and publishes the CurseForge file from
the tag. The `Release` workflow builds the same package with the BigWigs packager and attaches it to a GitHub
release. Both use the packager's rules in `.pkgmeta`, so the two zips match.

## One-time setup

1. Create the GitHub repository and push `main`.
2. CurseForge project > Settings > Source: link the repository (a link only; CurseForge does not add a webhook for you).
   Something must then tell CurseForge about each new tag. Use ONE of these, not both (two triggers package twice):
   - **Environment secret and variable (what this repo uses).** In GitHub > Settings > Environments > `prod`, add the
     API token (from https://www.curseforge.com/account/api-tokens) as the environment **secret** `CURSEFORGE_TOKEN`
     and the project ID as the environment **variable** `CURSEFORGE_PROJECTID`. Or keep both in the git-ignored
     `.env.prod` and run `python3 tools/curseforge.py sync` (GitHub CLI signed in). The `Release` workflow's last job,
     `curseforge`, runs in the `prod` environment after the checks, the tag and the GitHub release, and POSTs to
     CurseForge's package URL. Only that job sees the environment, so its protection rules (required reviewers, allowed
     branches and tags) gate the publish step and nothing else; if you restrict tags there, allow `v*`. The token is
     masked and never printed. If either value is missing the job fails with a message naming it. Update them after
     rotating the token.
   - **Webhook.** GitHub repository > Settings > Webhooks > Add webhook, Payload URL
     `https://www.curseforge.com/api/projects/<projectID>/package?token=<token>`, everything else default. The token
     sits in the webhook's URL, visible to repository admins. Check Recent Deliveries after a tag push.
   A tag CurseForge missed can be packaged without a new tag: `python3 tools/curseforge.py package` (reads `.env.prod`
   and prints only the HTTP status). Never commit the token; `.env.prod` is in `.gitignore` and `.pkgmeta` ignores it.
3. Optional: protect `main` and require the `CI` checks (`Offline tests and release checks`, `WoW Forever static
   validation`; `Build a test package` runs on pull requests only, since the packager skips tagged commits on a push to main and the
   `Release` workflow packages tags).
4. Optional: add a tag protection rule for `v*` so that only maintainers can push release tags.

## Each release

1. Change the version in **three** places, all the same: `## Version:` in `Pactolus.toc`, `ns.version` in `Core.lua`,
   and a new top `## <version>` heading in `CHANGELOG.md` with the release notes. (The changelog is what the
   CurseForge file page and the GitHub release show.)
   For a pre-release (beta 2, 3 ...) the `.toc` and `Core.lua` version stay `0.1.4`; add a new section **above** the
   earlier ones headed `## 0.1.4 - beta 2` (the check reads only the first word, so it must stay the .toc version) and
   keep the older sections below it as history. The packager sends the whole file as each release's changelog.
2. Update `docs/plans/pactolus/IMPLEMENTATION-MATRIX.md` (change log) if requirements changed.
3. Commit to `main` and wait for CI to pass.
4. Release, either way:
   - **Actions > Release > Run workflow** on `main` (recommended). It reruns the tests and `tools/check_release.py`,
     creates and pushes the tag only if they pass, then builds the package and the GitHub release. Leave
     "prerelease" empty for a full release (`v0.1.5`), or enter `beta1` for a Beta file (`v0.1.5-beta1`).
   - Or tag by hand: `git tag -a v0.1.5 -m "Pactolus 0.1.5"` then `git push origin v0.1.5`. The same checks run, but
     CurseForge packages the tag whether or not they pass, so wait for CI on `main` first.
5. The CurseForge **project description** is not part of any release: CurseForge's API can upload and update files but has
   no endpoint for the description. Keep it in `docs/release/CURSEFORGE.md` (section 2) and paste it into the project's
   editor when it changes; the GitHub overview (`README.md`) is updated in the same commit.
6. On CurseForge, check the new file: game version "WoW Forever" and the release type. The packager (and so
   CurseForge) marks a tag as Release, unless the tag contains "beta" (Beta) or "alpha" (Alpha). Commits without a
   tag are never published. The `## Version:` line stays `major.minor.patch`: `0.1.5-beta1` is only the tag.

## If something goes wrong

- **CurseForge never got the tag (no file after the Release run is green):** read the Release run's "Ask CurseForge to
  package the tag" step (HTTP 2xx means CurseForge accepted it), or run `python3 tools/curseforge.py package`. If both
  answer 2xx and no file appears, open a CurseForge support ticket with the repo and project links.

- **A tag was made with a wrong version:** delete the tag on GitHub (`git push origin :refs/tags/v0.1.5`), delete the
  file on CurseForge, fix, and release again. Never move a tag that has been published.
- **The check fails in CI:** run `python3 -I tools/check_release.py` locally; it lists every mismatch.
- **Using the Actions workflow to publish to CurseForge instead:** do not. CurseForge's own packager already does it,
  and turning both on uploads twice.
