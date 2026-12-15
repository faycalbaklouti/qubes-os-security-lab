# STYLE-WINDOWS Coverage Summary

All 8 assigned Windows-support repositories were cloned, analyzed across source code, CI templates, build/packaging configs, git history (`--since=2024-12-14 --no-merges` plus last-200 context), and complete GitHub PR/review datasets (`STYLE-DATA-20261214/prs/<repo>.jsonl`). No repository or PR dataset was missing.

## Coverage table

| Repository | Branch @ Commit | Code & CI | Git commits since 2024-12-14 (human / excl.) | PRs in dataset (human merged / total) | Guide (`repos/<repo>.md`) |
|---|---|---|---|---|---|
| `qubes-core-agent-windows` | `main` @ `02d51a15f6` | Complete | 16 / 0 | 13 / 21 | Complete |
| `qubes-gui-agent-windows` | `master` @ `e32cf3a072` | Complete | 11 / 4 (`hippalectryon-0`) | 10 / 16 | Complete |
| `qubes-installer-qubes-os-windows-tools` | `main` @ `90dcb223b2` | Complete | 28 / 0 | 9 / 12 | Complete |
| `qubes-pecheck` | `for-review` @ `fce643c018` | Complete (built & ran `make check` under GCC & Clang) | 38 / 0 | 1 / 2 | Complete |
| `qubes-vmm-xen-windows-pvdrivers` | `master` @ `b3a10ee8e6` | Complete | 38 / 0 (14 authored since cutoff; 24 rebased 2024-12-18) | 6 / 9 | Complete |
| `qubes-windows-tools-cross` | `main` @ `9190f5fc51` | Complete (deprecated R4.1/R4.2 placeholder) | 0 / 0 (69 all-time; last 2023-07-27) | 4 / 5 | Complete |
| `qubes-windows-utils` | `main` @ `4bc6bebc82` | Complete | 13 / 0 | 8 / 11 | Complete |
| `qvm-create-windows-qube` | `master` @ `3da35c5dba` | Complete (ran `.travis.yml` `shellcheck` locally) | 15 / 0 | 14 / 25 | Complete |

## Deliverables
- `repos/<repo>.md`: 8 per-repository style guides (each 44–65 lines, all 9 required sections, backed by `file:line` and PR links).
- `FAMILY.md`: family-wide patterns, cross-repo comparison table, and 6 evidence-backed corrections/additions with replacement text for `qubes-code-quality` and `qubes-description-quality`.
- `data/code_style.json`: git blob EOL distributions, MSBuild `.vcxproj` compiler flags, and source line-length/indentation/brace statistics.
- `data/git_commits.json`, `data/git_commits.csv`: commit metrics for `--since=2024-12-14 --no-merges` and last-200 non-merge commits across all 8 repos.
- `data/pr_stats.json`, `data/pr_stats.csv`: PR description word-count and structure statistics across all 101 PRs (65 human merged, family median 8.0 words, p75 20.0 words).
- `STATUS`: `done`.

## Missing data
None. All 8 repositories and all 8 `prs/<repo>.jsonl` datasets (with `.done` markers) were present and analyzed.
