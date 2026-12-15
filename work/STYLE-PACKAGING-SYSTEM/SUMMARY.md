# Summary: System Packaging Style Guides

Coverage: **27/27** repositories complete across source code, CI/lint config, 2-year git history (`--since=2024-12-14 --no-merges`, plus all-time history for dormant repos), and GitHub PR/review datasets (`0` missing datasets; `qubes-flashrom` has `0` PRs on GitHub).

## Deliverables
- `repos/<repo>.md`: 27 per-repository style guides (all <= 120 lines, exact 9-section structure).
- `FAMILY.md`: cross-family conventions, subfamily differences, shared legacy Debian DNF stack guide, and 6 concrete corrections/additions with proposed replacement text for the installed `qubes-code-quality` and `qubes-description-quality` skills.
- `data/commits.json`, `data/commits.csv`: 2-year and recent-200 commit statistics (bots and excluded AI accounts tracked separately).
- `data/prs.json`, `data/prs.csv`: PR description and structure statistics across all 735 PRs (459 merged human, 71 closed-unmerged human, 16 open human, 189 excluded).
- `data/repo_surveys.json`: repository layout, specs, CI templates, `.qubesbuilder`, and HEAD commits read.

## Coverage Table

| Repository | Default branch & HEAD | 2y Human Commits (Raw) | PR Dataset (Total / Merged Human / Closed) | PR Median / P75 Words | Status |
|---|---|---:|---|---:|---|
| `qubes-dnf` | `master` `e55a7f6d605c` (2020-12-22) | 0 (0) | 3 / 3 / 0 | 0.0 / 1 | done |
| `qubes-dracut` | `main` `c695d135c9fd` (2024-10-10) | 0 (0) | 2 / 1 / 1 | 12.0 / 12 | done |
| `qubes-flashrom` | `main` `f2e351d0e9fb` (2023-06-19) | 0 (0) | 0 / 0 / 0 | n/a / n/a | done |
| `qubes-grub2` | `main` `a5cc7a29b574` (2026-07-06) | 10 (10) | 21 / 18 / 2 | 12.0 / 28 | done |
| `qubes-grub2-theme` | `main` `7e892f89ca68` (2023-02-05) | 0 (0) | 6 / 6 / 0 | 2.0 / 6 | done |
| `qubes-grubby-dummy` | `main` `37a8dd883eba` (2023-11-20) | 0 (0) | 2 / 2 / 0 | 6.0 / 9 | done |
| `qubes-intel-microcode` | `main` `0968cfa9b7f4` (2026-11-16) | 10 (10) | 15 / 14 / 1 | 3.0 / 7 | done |
| `qubes-libcomps` | `master` `262f1fb1ffb3` (2020-12-08) | 0 (0) | 2 / 2 / 0 | 0.0 / 0 | done |
| `qubes-libdnf` | `master` `3419064f55b3` (2021-01-23) | 0 (0) | 3 / 3 / 0 | 0.0 / 3 | done |
| `qubes-librepo` | `master` `7ff285bae906` (2020-11-25) | 0 (0) | 2 / 2 / 0 | 0.0 / 0 | done |
| `qubes-libsolv` | `master` `ea7cffc5dbc5` (2020-11-15) | 0 (0) | 2 / 1 / 1 | 0.0 / 0 | done |
| `qubes-linux-firmware` | `main` `a3fb4efe4df0` (2026-11-25) | 35 (35) | 15 / 14 / 1 | 2.0 / 6 | done |
| `qubes-linux-kernel` | `main` `e5a69ec5ac2d` (2026-12-10) | 74 (117) | 200 / 17 / 9 | 12.0 / 29 | done |
| `qubes-linux-pvgrub2` | `main` `b39598f0530e` (2026-11-10) | 8 (9) | 17 / 15 / 1 | 3.0 / 16 | done |
| `qubes-lvm2` | `main` `71e3c838dfdd` (2026-11-04) | 8 (8) | 6 / 5 / 1 | 13.0 / 27 | done |
| `qubes-meta-packages` | `main` `df1b8331515c` (2026-10-15) | 38 (38) | 93 / 77 / 10 | 3.0 / 12 | done |
| `qubes-plymouth` | `master` `6d714f2b1f42` (2023-02-11) | 0 (0) | 1 / 1 / 0 | 14.0 / 14 | done |
| `qubes-qubes-release` | `main` `f5da609b469d` (2026-09-20) | 36 (36) | 38 / 31 / 4 | 3.0 / 9 | done |
| `qubes-repo-templates` | `main` `40d5fc14e48a` (2026-09-20) | 3 (3) | 7 / 7 / 0 | 3.0 / 6 | done |
| `qubes-sbsigntools` | `main` `44dcde72db4b` (2024-04-22) | 0 (0) | 3 / 2 / 1 | 6.5 / 8 | done |
| `qubes-seabios` | `main` `be587ae88f86` (2023-07-04) | 0 (0) | 6 / 6 / 0 | 8.5 / 27 | done |
| `qubes-vmm-xen` | `main` `9b0525df4bcc` (2026-12-08) | 60 (61) | 200 / 154 / 30 | 8.0 / 24 | done |
| `qubes-vmm-xen-guest` | `main` `6e817bba5dd3` (2025-07-30) | 7 (7) | 1 / 1 / 0 | 22.0 / 22 | done |
| `qubes-vmm-xen-stubdom-legacy` | `main` `63ae2dadc418` (2026-11-10) | 0 (1) | 7 / 6 / 0 | 1.5 / 10 | done |
| `qubes-vmm-xen-stubdom-linux` | `main` `33cfacfd50a1` (2026-11-29) | 17 (17) | 77 / 66 / 9 | 10.0 / 27 | done |
| `qubes-vmm-xen-unified` | `main` `72758f9ad5e7` (2026-06-10) | 12 (12) | 2 / 1 / 0 | 6.0 / 6 | done |
| `qubes-zfs` | `main` `b6b27b0ea413` (2026-12-04) | 13 (13) | 4 / 4 / 0 | 0.0 / 0 | done |

## Missing Data
- None. All 27 `.jsonl`/`.done` PR datasets completed and were analyzed (`qubes-flashrom.jsonl` is empty because `QubesOS/qubes-flashrom` has 0 PRs on GitHub).
- 13 of 27 repositories had 0 human commits in the 2-year window (`--since=2024-12-14 --no-merges`): the 5 frozen R4.1 Debian DNF stack repos (`qubes-dnf`, `qubes-libcomps`, `qubes-libdnf`, `qubes-librepo`, `qubes-libsolv`), `qubes-vmm-xen-stubdom-legacy` (only 1 excluded AI README commit in 2y), and 7 low-churn R4.1/R4.2 RPM wrappers (`qubes-dracut`, `qubes-flashrom`, `qubes-grub2-theme`, `qubes-grubby-dummy`, `qubes-plymouth`, `qubes-sbsigntools`, `qubes-seabios`). Their guides report both the 0 two-year count and their full historical commit norms.

## Key Findings Against General Skills
- **Zero CI linters across all 27 repos** (`0/27` include `common.yml`), and only `2/27` have an RPM `%check` (`qubes-sbsigntools`, `qubes-vmm-xen-unified`). Verification is `qubes-builderv2` build + install + `repro` (`allow_failure: true`) + `openQArun` (5 core repos) + live boot/package tests.
- **Ultra-terse PR descriptions:** Across 459 merged human PRs, median visible word count is **5** (p75 **20**, p90 **39**), **27.5%** have empty bodies, **0/459** use headings, and **0/459** use `<details>` folds. `qubes-description-quality`'s 190-word baseline reflects our own past PRs, not system-packaging maintainers.
- **Missing packaging idioms:** `# BEGIN QUBES SPECIFIC PART` markers (`xen.spec.in`, `linux-firmware.spec.in`), `%dnl` macro comments (`qubes-vmm-xen#196`), `systemd-run` deferred RPM DB key updates (`qubes-release.spec.in:123`, `qubes-meta-packages#50`), dead `series.conf` in `qubes-linux-kernel` (`#1344`), `VERBOSE: 0` CI log limits (`qubes-linux-pvgrub2#6`), and frozen/builderv1-only repo gating.
