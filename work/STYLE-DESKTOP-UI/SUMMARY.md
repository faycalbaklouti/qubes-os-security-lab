# STYLE-DESKTOP-UI summary

Per-repository style guides for the 13 desktop and management UI repositories, built from their code, CI, git history and the GitHub PR export of 14 Dec 2026.

## Coverage

All 13 repositories are done. `repos/` holds 14 files: one guide per repository (each with the nine required sections, 49-98 lines) plus `_desktop-environments-shared.md`, which the six desktop packages point to.

| Repository | Guide | PRs in export | Merged human PRs | Human commits since 2024-12-14 | Notes |
|---|---|---|---|---|---|
| qubes-desktop-linux-manager | full | 200 | 142 | 166 | |
| qubes-manager | full | 200 | 165 | 107 | |
| qubes-desktop-linux-menu | full | 76 | 55 | 39 | |
| qubes-desktop-linux-common | full | 83 | 71 | 21 (13 without one AI-assisted contributor) | five-year view added |
| qubes-artwork | full | 55 | 44 | 8 | five-year view added |
| qubes-disk-password-gui | full, thin evidence | 4 | 2 | 0 | dormant since 2024; whole history used |
| qubes-gnome-software-plugin | full, thin evidence | 1 | 1 | 7 | one PR only |
| qubes-desktop-linux-xfce4 | short + shared | 39 | 28 | 5 | five-year view added |
| qubes-desktop-linux-xfce4-xfwm4 | short + shared | 25 | 19 | 3 | five-year view added |
| qubes-desktop-linux-kde | short + shared | 24 | 19 | 3 | five-year view added |
| qubes-desktop-linux-i3 | short + shared | 56 | 40 | 3 | five-year view added |
| qubes-desktop-linux-i3-settings-qubes | short + shared | 29 | 26 | 19 | |
| qubes-desktop-linux-awesome | short + shared | 25 | 18 | 0 | dormant since 2024-08 |

Data: every PR export arrived (all 13 `.done` markers). Nothing was missing, but disk-password-gui (4 PRs) and gnome-software-plugin (1 PR) have too little review history to measure norms; their guides say so and point to the closest repository.

## Main findings

- Merged PRs by maintainers and regular contributors have a median of 11 visible words (630 PRs, p90 56); none uses `<details>`. Merged AI-disclosed PRs have 116, our own 13 PRs here 487. The general description skill's "median 190, target 150, limit 250" is an order of magnitude too loose for this family (FAMILY.md 3.7).
- The menu's CI runs `black -l80` although its `.pylintrc` says 88; qubes-manager, desktop-linux-common and disk-password-gui are not black-formatted at all (FAMILY.md 3.1).
- Reviewers asked 7 times to squash and never for a tests-first commit split (FAMILY.md 3.5); GUI tests must use core-admin-client's mocks, never `unittest.mock.Mock` (3.4).
- marmarek merged 658 of 663 merged PRs; 79 of 163 recent merge commits copy the PR description into signed history (3.11).

FAMILY.md section 3 lists 12 items with evidence and proposed replacement text for `qubes-code-quality` (SKILL.md and `references/repos.md`) and `qubes-description-quality`. Item 3.10 (disclosure wording) needs the user's decision because AGENTS.md fixes the exact line.

## Method and caveats

`data/method.md` explains the classification and counting. AI-assisted PRs are identified by disclosure or by the hippalectryon-0 account; undisclosed AI-assisted PRs can remain in the "human" set. `data/sensitivity_strict_human.json` repeats the numbers without every account that disclosed AI use anywhere in the family: medians move by 0-2 words, except desktop-linux-common's commit subjects (45 to 34 characters), where the guide uses the strict numbers. Quotes from public threads are under 20 words and linked; the guides name no lab hosts, addresses or internal IDs.

## Observations for the tracker (non-security; nothing prepared or queued)

Found while reading; no PR, issue or judge item was prepared, per the 14 Dec stop on non-security submissions:
1. qubes-desktop-linux-xfce4-xfwm4: `series-debian.conf` still lists `0009-XXX-Reduce-error-trap-leak.patch`, which commit `08a11f2` removed from the repository and the spec.
2. qubes-desktop-linux-manager: `Development_documentation.md:66` says `./runtest.sh`; the script is `run-tests.sh`.
3. qubes-manager: `README.md` still says tests run with `python3 test_name.py -v`; CI uses pytest through `run-tests.sh`.
4. qubes-disk-password-gui: `.pyc` files are committed under `disk_password_gui/tests/__pycache__/`, and CI includes only the r4.1 and r4.2 templates.
5. qubes-desktop-linux-awesome: CI includes only the r4.2 templates.
6. qubes-gnome-software-plugin: the spec hardcodes `gs_plugin_version 23` for the install path while meson detects the plugin API version.

## Not done

Nothing was posted, pushed or mailed. No proof-for-publish folders: this lane produced reference documents only.

## Files

`repos/` (14), `FAMILY.md`, `SUMMARY.md`, `STATUS`, `data/`: `commits.csv`, `commit_stats.json`, `commit_norms_human.json`, `commit_norms_5y_quiet_repos.json`, `sensitivity_strict_human.json`, `pr_stats.json`, `review_stats.json`, `family_table.csv`, `family_summary.json`, `method.md`.
