# STYLE-GUI Coverage Summary

All five listed GUI virtualization repositories were cloned on their default branch (`main`), read in full across code, CI, build, and packaging files, analyzed across git history (`git log --since=2024-12-14 --no-merges`, plus wider history where recent activity was sparse), and paired with their complete GitHub PR/review datasets (`prs/<repo>.jsonl`, all 5 `.done` markers verified).

## Repository coverage

| Repository | Default branch commit read | Commits since 2024-12-14 (all / human) | PR dataset (`prs/<repo>.jsonl`) | Guide |
|---|---|---|---|---|
| `qubes-gui-agent-linux` | `2ff799ab8542` (2026-11-25) | 94 / 87 (7 AI-assisted excluded) | 200 PRs (149 merged human, 11 excluded, 27 closed, 13 open) | `repos/qubes-gui-agent-linux.md` |
| `qubes-gui-agent-xen-hvm-stubdom` | `9c7c0302c40b` (2026-11-29) | 5 / 5 (recent-50 also computed) | 13 PRs (13 merged human, 0 closed, 0 open) | `repos/qubes-gui-agent-xen-hvm-stubdom.md` |
| `qubes-gui-daemon` | `4d8c2519ec70` (2026-12-05) | 55 / 48 (7 AI-assisted excluded) | 200 PRs (141 merged human, 6 excluded, 29 closed, 24 open) | `repos/qubes-gui-daemon.md` |
| `qubes-gui-rust` | `d5fa72c40e6e` (2023-09-27) | 0 / 0 (all 221 `main` commits analyzed; `origin/recreate` checked) | 5 PRs (3 merged human, 1 closed, 1 open review container) | `repos/qubes-gui-rust.md` |
| `qubes-virtgpu-host` | `b81683f9b12d` (2026-08-12) | 71 / 55 (16 `dependabot[bot]` excluded; split 10 Qubes vs 45 upstream) | 0 PRs (`.done` present, 0-byte `.jsonl`; commits pushed directly to `main`) | `repos/qubes-virtgpu-host.md` |

## Missing or limited data notes

- No PR dataset was missing: all five `prs/<repo>.done` files completed before finalization.
- `qubes-virtgpu-host` has 0 GitHub pull requests (`prs/qubes-virtgpu-host.jsonl` is empty), so PR description and review culture sections state that directly and infer expectations from the code, `README.md`, and Val Packett's 10 Qubes commits.
- `qubes-gui-rust` has 0 commits on `main` since `2024-12-14` (`main` last updated `2023-09-27`; `origin/recreate` merged the 2022 PR #4 on `2026-06-09`), so commit statistics report both the 0-commit 2-year window and all 221 non-merge commits on `main`.
- `qubes-gui-agent-xen-hvm-stubdom` has 5 commits since `2024-12-14` and 0 closed-unmerged PRs, so commit statistics report both the 5-commit 2-year window and the last 50 commits.

## Deliverables

- `repos/<repo>.md` (5 files, each 58–75 lines, exact 9-section structure, zero lab/internal identifiers, all quotes < 20 words and linked)
- `FAMILY.md` (cross-repo synthesis, comparison matrix, and concrete replacement text for `qubes-code-quality` and `qubes-description-quality`)
- `data/`: `commit_stats.json`, `commit_stats.csv`, `pr_stats.json`, `pr_stats.csv`, and per-repo `prs_<repo>.json` (excluding raw `git_raw.json` dump to keep `data/` clean and compact)
- `SUMMARY.md` and `STATUS` (`done`)
