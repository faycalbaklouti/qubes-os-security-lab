# Style guides for the qubes-app-* repositories: summary

All 13 guides are written, one per repository in repos/, each with the nine required sections. FAMILY.md covers what the family shares, how the repositories differ, and 18 proposed corrections to the installed skills (9 for qubes-code-quality, 6 for qubes-description-quality, 3 for references/repos.md), each with evidence and replacement text. The statistics, the scripts that produced them and the classification of excluded submissions are in data/.

## Coverage

| Repository | `main` read | Commits since 2024-12-14 (norm) | PRs in dataset | Merged norm PRs | Guide lines |
|---|---|---|---|---|---|
| qubes-app-linux-gpg-sign | 22cf7879463b | 2 (1) | 1 | 0 | 54 |
| qubes-app-linux-img-converter | a2a93245a43c | 3 (2) | 27 | 20 | 66 |
| qubes-app-linux-input-proxy | 6a517c4c7dff | 17 (10) | 44 | 40 | 79 |
| qubes-app-linux-pdf-converter | 7ea66b6b668d | 55 (23) | 68 | 39 | 83 |
| qubes-app-linux-snapd-helper | 98932848c9be | 1 (0) | 11 | 9 | 52 |
| qubes-app-linux-split-gpg | 7cf73390709f | 48 (31) | 124 | 111 | 89 |
| qubes-app-linux-split-gpg2 | c72f19ce425e | 75 (57) | 43 | 37 | 81 |
| qubes-app-linux-split-ssh | b7082e9c22cf | 5 (4) | 3 | 2 | 60 |
| qubes-app-linux-usb-proxy | 4591e95c053a | 33 (24) | 64 | 49 | 79 |
| qubes-app-shutdown-idle | 5d99d3b3bfd9 | 6 (4) | 26 | 25 | 58 |
| qubes-app-thunderbird | 1a30e78ce545 | 1 (0) | 19 | 17 | 53 |
| qubes-app-u2f | c3e581b080c4 | 20 (12) | 29 | 19 | 81 |
| qubes-app-yubikey | da8f9e368261 | 0 (0) | 25 | 21 | 67 |

All 13 PR datasets arrived and were used; nothing is missing. Seven repositories have too few recent commits for window statistics (gpg-sign, img-converter, snapd-helper, split-ssh, shutdown-idle, thunderbird, yubikey), so their guides use whole-history or last-150 figures, and gpg-sign and split-ssh lean on their sister repositories. Every guide says which basis it uses.

## Main findings

- Merged PR bodies here are tiny: since Dec 2024 the median is 23 visible words (p90 72, n=76). No merged PR in the family uses a `<details>` fold, and headings appear in 0.3%. Our 7 PRs in these repositories have a median of 490 visible words, so FAMILY.md D1 proposes a family budget of target 60 and limit 120.
- No repository runs black in CI, and black would rewrite whole modules in most (FAMILY.md K1). Formatting rules come from each file and the guides.
- marmarek merges 388 of 389 merged PRs with merge commits, so every PR commit lands as written and its subject goes into the Debian changelog. Contributors never bump versions.
- The most frequent design objection is mixed-version compatibility between the two ends of a qrexec service or between dom0 and template packages. The installed skills don't cover it (FAMILY.md K3).

## Method and judgement calls

- Norms come from maintainers, the Qubes team and regular human contributors. 25 agent-style PRs (one GSoC contributor's pdf-converter series, u2f #41) and 13 disclosed AI-assisted PRs are left out as norms but kept as review evidence. The evidence per account is in data/classification.md. That classification is a judgement; anyone disagreeing can re-run `data/scripts/pr_stats.py` with a different list.
- Local CI runs (data/ci-local-runs.txt) differ from GitLab CI in tool versions and user. u2f's pylint 4.2 gives 9.99/10 on `main`, and one pdf-converter test fails only as root. The guides say so where it matters.
- No GitHub API calls were made; all PR data came from the orchestrator's dataset. Nothing was posted, pushed or queued, and nothing needs publishing, so there is no proof-for-publish folder.

## Things noticed while reading (not filed; none has user-visible or security impact)

- qubes-app-linux-gpg-sign: `qubes-gpg-sign-armor` still calls the prototype's `qubes.GpgSign` service, but no package installs it.
- qubes-app-linux-input-proxy: the fuzz target builds only with `-DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION` (oss-fuzz sets it); the plain `make -C fuzz` stops at an `#error`.
- qubes-app-u2f: with current pylint (4.2), `main` has two messages (`logging-format-interpolation`, `inconsistent-return-statements`), so the unpinned CI pylint job may go red for unrelated PRs.
- qubes-app-linux-snapd-helper, qubes-app-thunderbird and qubes-app-yubikey still build only for r4.1 and r4.2 in CI.
