# Agent and dom0 tools style guides: summary

All eight repositories have a guide in `repos/`, built from the code at the commits below, the git history, the CI configuration (each repository's `.gitlab-ci.yml` plus QubesOS/qubes-continuous-integration `47b178b`) and the PR dataset of 14 Dec 2026. `FAMILY.md` has the shared norms, the differences and 13 corrections to the installed skills, each with evidence and replacement text. No PR data was missing: all eight PR files arrived during the run.

## Coverage

| Repository | Guide | Code read at | Commits used | PRs in dataset | CI commands run on `main` |
|---|---|---|---|---|---|
| qubes-core-agent-linux | `repos/qubes-core-agent-linux.md` | `573c5c0` | 232 of 246 since 2024-12-14 | 200 (2019-2026) | shellcheck clean; 34 unit tests run, 2 skipped, `test_xdg` needs PyGObject |
| qubes-core-admin-linux | `repos/qubes-core-admin-linux.md` | `f2120f6` | 104 of 116 since 2024-12-14 | 200 (2019-2026) | black and pylint clean; 45 tests pass; mypy 2.4.1 reports 1 existing error |
| qubes-video-companion | `repos/qubes-video-companion.md` | `b9a06e9` | 34 of 37 since 2024-12-14 | 43 (all) | shellcheck clean; pylint only `import-error` for `gi` without PyGObject |
| qubes-dist-upgrade | `repos/qubes-dist-upgrade.md` | `2e50777` | 35 of 36 since 2024-12-14 | 26 (all) | builds only in CI; shellcheck (not in CI) shows 8 existing findings |
| qubes-fwupd | `repos/qubes-fwupd.md` | `6029cc3` | 10 of 11 since 2024-12-14 | 12 (all) | tarball signature good; all 11 patches apply; 27 Qubes tests OK, 15 skipped |
| qubes-antievilmaid | `repos/qubes-antievilmaid.md` (also holds the family rules) | `c085d77` | 357, all time (none since Aug 2024) | 49 (all) | both shellcheck jobs clean |
| qubes-tpm-extra | `repos/qubes-tpm-extra.md` (short, points to antievilmaid) | `90d4421` | 16, all time | 7 (all) | builds only |
| qubes-trousers-changer | `repos/qubes-trousers-changer.md` (short, points to antievilmaid) | `5983773` | 20, all time | 8 (all) | builds only |

Tools used for the checks: shellcheck 0.11.0, black 26.12.0, pylint 4.2.0, mypy 2.4.1, pytest, in a scratch virtualenv on the lane host (removed afterwards); CI itself uses Fedora's packaged versions.

## Method

- Norms come from maintainers and regular human contributors only. Left out everywhere: bots, our 22 PRs, and 39 AI-generated or AI-disclosed PRs (the account hippalectryon-0 and PRs whose text discloses AI use); all are listed in `data/pr-summary.json` under `excluded`. Commits from those PRs were removed from the commit statistics by matching the PR commit IDs (`data/excluded-commit-shas.txt`), plus one commit authored `anon <@>` from an AI-generated PR.
- Visible words use the `qubes-description-quality` D6 counter (no folds, no fenced code, no URL targets) plus removal of HTML comments.
- The PR dataset holds the 200 most recently updated PRs per repository, so the two large repositories reach back to 2019; each guide also gives the since-Dec-2024 numbers.
- Statistics: `data/commit-summary.{json,csv}`, `data/pr-summary.{json,csv}`, `data/family-table.csv`, per-commit rows `data/commits-<repo>.json`, per-PR rows `data/prs-<repo>.json`, review texts `data/review-<repo>.jsonl`. Scripts: `data/scripts/commit_stats.py`, `pr_stats.py`, `dump_reviews.py` (run `EXCLUDE_SHAS=data/excluded-commit-shas.txt python3 commit_stats.py <clones> <out> <repos...>` and `python3 pr_stats.py <pr dir> <out> <repos...>`).

## Main findings for the skills

- The description skill's norm of "median 190 visible words" is the median of eight of our own merged PRs. Merged PRs by maintainers and regular contributors in this family have a median of 19 visible words (p75 43, p90 75, 401 PRs), and none has a fold. Our 22 PRs in these repositories have medians of 119-629 visible words, 19 with folds.
- black runs only on core-admin-linux's `vmupdate/`; elsewhere the general "black `-l80`" rule would reformat code that CI does not format.
- Versions, `rel` and changelogs are always the maintainer's; commit subjects become Debian and RPM changelog entries.
- Missing from the skills: openQA results as a review gate, integration tests in qubes-core-admin, the `For:` reference form and cross-repository auto-close, the family's untrusted-input helpers, and the setups every change must keep working. Replacement texts are in `FAMILY.md` section 3.

## Incidental observations (not verified at runtime, nothing prepared)

- qubes-fwupd: the Debian VM package applies only `debian-pkg/debian/patches/series` (one patch), not the RPM's Qubes patches, including `0007`, which changes the VM-side `fwupd_download_updates.py` (qubes-issues#10315). Debian-based UpdateVMs may therefore lack that fix. This comes from reading the packaging files only; no Debian build or run was done. It is a non-security observation, so no PR, issue or note was prepared.
- qubes-antievilmaid: the README still says only TPM 1.2 is supported, while the code has had TPM 2.0 support since 2023 (`87175b0`). Documentation only; nothing prepared.

## Submissions

None. This lane prepared no PR, issue, comment or mail and queued nothing for the judge, so no duplicate check was needed.
