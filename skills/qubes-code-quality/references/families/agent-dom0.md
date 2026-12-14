# Family: agent-dom0

Agent and dom0 tools family: shared norms, differences.

Repositories: qubes-core-agent-linux, qubes-core-admin-linux, qubes-video-companion, qubes-dist-upgrade, qubes-fwupd, qubes-antievilmaid, qubes-tpm-extra, qubes-trousers-changer. Per-repository guides are in `repos/<repo>.md`; numbers come from the study data (commits since 2024-12-14, or all time for the three repositories without commits since then; PR data from a GitHub API collection of 14 Dec 2026, up to 200 most recently updated PRs per repository with their reviews and comments; bots, our account and AI-generated or AI-disclosed submissions left out of every norm).

| Repository | Test | Guide |
|---|---|---|
| qubes-antievilmaid | none in the repository; boot real hardware with a TPM and TXT | [repos/qubes-antievilmaid.md](../repos/qubes-antievilmaid.md) |
| qubes-core-admin-linux | `PYTHONPATH=~/core-admin-client ./run-tests.sh` (pytest on `vmupdate/tests`) | [repos/qubes-core-admin-linux.md](../repos/qubes-core-admin-linux.md) |
| qubes-core-agent-linux | `./run-tests` (builds `qubes-rpc`, then `python3 -m coverage run -m unittest discover -p 'test_*.py' -v`) | [repos/qubes-core-agent-linux.md](../repos/qubes-core-agent-linux.md) |
| qubes-dist-upgrade | none in CI; the openQA `release_upgrade` job is the real test | [repos/qubes-dist-upgrade.md](../repos/qubes-dist-upgrade.md) |
| qubes-fwupd | `cd contrib/qubes && python3 -m unittest -v test.test_qubes_fwupdmgr` (not run in CI) | [repos/qubes-fwupd.md](../repos/qubes-fwupd.md) |
| qubes-tpm-extra | none; test on hardware with the matching TPM | [repos/qubes-tpm-extra.md](../repos/qubes-tpm-extra.md) |
| qubes-trousers-changer | none; on hardware: identify, migrate, then seal and unseal | [repos/qubes-trousers-changer.md](../repos/qubes-trousers-changer.md) |
| qubes-video-companion | integration tests `tests/qvctests/integ.py` (`qubes.tests.extra` entry point, run by openQA) | [repos/qubes-video-companion.md](../repos/qubes-video-companion.md) |

## 1. What holds across the family

1. **One merger, local merges.** marmarek merged every merged PR in the datasets, as signed `Merge remote-tracking branch 'origin/pr/N'` commits (core-agent-linux 78 of 85 merges since Dec 2024, core-admin-linux 28 of 30); there are no squash merges, so each commit of a PR lands as written.
2. **Versions and changelogs are the maintainer's.** All 67 `version` commits since Dec 2024 in the five active repositories are marmarek's `version X.Y.Z` (fwupd and video-companion `X.Y.Z-R` with a `rel` file). Every RPM spec ends with `%changelog`/`@CHANGELOG@`, and `debian/changelog` lists the release's commit subjects grouped by author (core-agent-linux `d8c24ad`, video-companion `b9a06e9`, fwupd `6029cc3`). Commit subjects are therefore user-visible release notes.
3. **Commits are small, signed and plainly titled.** Median 1-2 files and 4-10 changed lines per commit (fwupd's patch files: 17); 94-100 % carry an OpenPGP signature in the five active repositories; `Signed-off-by:` is rare there (0-3 per repository; the 41 in antievilmaid come from one company's TPM 2.0 work). Subject medians are 32-44 characters in the four larger active repositories, p90 49-73; with a `component:` prefix the summary is lowercase; final periods are rare (0-9 per repository).
4. **Issue references use two forms.** `Fixes QubesOS/qubes-issues#N` closes, a bare `QubesOS/qubes-issues#N` relates; ben-grande writes `For: <issue URL>`. 21-43 % of commits in the active repositories carry one.
5. **Descriptions are short.** Across 401 merged PRs by maintainers and regular contributors, the visible text has a median of 19 words (p75 43, p90 75, max 347; the study data). None has a `<details>` fold, no core-team PR has a heading, and code blocks appear only to show an error message. A one-commit PR usually repeats its commit message.
6. **Packaging is reviewed on every new file.** New files go into the Makefile or spec install step, the RPM `%files` and, where packaged, `debian/*.install` in the same commit; reviewers point out missing entries again and again (core-agent-linux #540, #627, #680; core-admin-linux #101, #131).
7. **Builds are the main CI; behaviour is tested in openQA.** Every repository builds packages in GitLab CI from the shared templates; linters differ (section 2). Behaviour across qubes is tested by integration tests in qubes-core-admin or the component's `qubes.tests.extra` entry point, which marmarek runs in openQA and quotes in review (core-admin-linux #191, core-agent-linux #592, dist-upgrade #15).
8. **Review asks are consistent**: reuse the existing helper, keep every other caller and setup working (salt, GUI updater, headless and minimal qubes, Whonix, Debian, Arch, KDE, NixOS, no-hostonly initramfs), fix the cause, keep errors visible, put the change in the layer that owns it, squash fixups and avoid merge commits, and disclose AI use (core-agent-linux #679, core-admin-linux #209).

## 2. Where the repositories differ

| Repository | Lint and format in CI | Tests | Main languages | Merged-PR visible words median / p75 / p90 |
|---|---|---|---|---|
| core-agent-linux | shellcheck `-e SC1117`; no Python formatter | `./run-tests` (unittest), integration tests in core-admin | POSIX sh, bash, pre-black Python, C | 30 / 59 / 82 |
| core-admin-linux | black `-l80` and pylint on `vmupdate/`, mypy | `./run-tests.sh` (pytest), integration tests in core-admin | black-formatted typed Python, bash, C | 17 / 38 / 62 |
| video-companion | shellcheck `-x -e SC1117`, pylint on `sender receiver scripts` | `tests/qvctests` via `qubes.tests.extra` (openQA) | Python (GStreamer), sh, qubesd extension | 21 / 45 / 111 |
| dist-upgrade | none | none in CI; openQA `release_upgrade` | bash | 13 / 22 / 42 |
| fwupd | none | upstream `contrib/qubes/test`, run by hand | patches to upstream fwupd | 22 / 23 / 141 |
| antievilmaid | shellcheck `-s bash` | none; real TPM and TXT hardware | bash with `set -euo pipefail` | 11 / 28 / 68 |
| tpm-extra, trousers-changer | none | none | sh, bash, one C file | 3 / 5 / 7 and 5 / 12 / 45 |

Other differences: core-agent-linux, video-companion and fwupd's `-vm` package run in qubes on Fedora, Debian and Arch, so they have three packagings; the rest are dom0-only RPMs. antievilmaid, tpm-extra and trousers-changer have had no commits since August 2024, so their norms come from 2015-2024. dist-upgrade's `release4.2` branch equals `main`: the R4.3 upgrade code runs on R4.2. fwupd's Debian package applies only its own patch series, not the RPM's Qubes patches.

## 3. Decisions taken as given, with the data next to them

- **Full traces folded in PR bodies (user, 14 Dec).** None of the 401 merged human PRs here has a fold, while our 22 PRs in these repositories have per-repository medians of 119-629 visible words and 19 of them carry folds. Under the decision, the visible part has to meet section 3.2's budget on its own.
- **`[kind:priority]` title suffix (user, 14 Dec).** Merged PR titles have a median of 21-46 characters before any suffix. Merges are local merge commits, so the title never becomes a commit subject in this family.
- **No `Co-authored-by` tool trailer (user, 14 Dec).** Our fwupd commit `ea046ed` still carries one; no maintainer or regular contributor commit in these repositories has a tool trailer.
- **AI disclosure.** Maintainers require it (core-agent-linux #679, core-admin-linux #209). AI-assisted contributors whose PRs were merged wrote one line saying what the tool did (core-admin-linux #230, core-agent-linux #674); our line is fixed as `Written with AI assistance.`.
