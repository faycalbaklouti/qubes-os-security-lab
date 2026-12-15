# Summary: Tools, Packaging, Rust VMM, and Xen Forks Style Guides

All 14 target repositories were cloned, audited at the source/CI/packaging/git level, combined with complete GitHub PR and review datasets (`14/14` `.done` files present; zero missing datasets), and written as per-repository guides under `repos/<repo>.md` alongside `FAMILY.md` and computed statistics in `data/`.

## Coverage Table

| Repository | Default branch | Commit read | Commits analyzed (window) | Total PRs | Merged human PRs | Excluded PRs | Guide |
|---|---|---|---|---:|---:|---:|---|
| `panic_report` | `main` | `057d15f51b` | 8 (`>= 2024-12-14`) | 0 | 0 | 0 | `repos/panic_report.md` |
| `qubes-dummy-backlight` | `main` | `25761cb632` | 4 (`>= 2024-12-14`) | 3 | 3 | 0 | `repos/qubes-dummy-backlight.md` |
| `qubes-dummy-psu` | `main` | `4602afb3f9` | 8 (`>= 2024-12-14`) | 7 | 7 | 0 | `repos/qubes-dummy-psu.md` |
| `qubes-g2g-report` | `master` | `e346cb60e3` | 0 since 2024-12-14; 47 all-time | 4 | 3 | 0 | `repos/qubes-g2g-report.md` |
| `qubes-remote-support` | `main` | `a3ca3f5e02` | 0 since 2024-12-14; 73 all-time | 8 | 8 | 0 | `repos/qubes-remote-support.md` |
| `qubes-screenshot-helper` | `main` | `994f218bc4` | 0 since 2024-12-14; 19 all-time | 3 | 3 | 0 | `repos/qubes-screenshot-helper.md` |
| `qubes-system76-firmware` | `master` (Qubes RPM on `main`) | `b64262e187` / `eb9f06d8` | 0 since 2024-12-14; 164 all-time (`master`), 1 (`main`) | 0 | 0 | 0 | `repos/qubes-system76-firmware.md` |
| `qubes-vhost-frontend` | `xenbus` | `890f0694dd` | 33 (`>= 2024-12-14`) | 0 | 0 | 0 | `repos/qubes-vhost-frontend.md` |
| `qubes-xscreensaver` | `main` | `e34e81348e` | 9 (`>= 2024-12-14`) | 19 | 16 | 0 | `repos/qubes-xscreensaver.md` |
| `qubes-zfs-dkms` | `main` | `5df69e7ff0` | 21 (`>= 2024-12-14`) | 6 | 5 | 0 | `repos/qubes-zfs-dkms.md` |
| `rust-vmm` | `main` (Qubes on `os-handle`) | `5ea92a2106` / `f811a5d0` | 481 human + 102 bot (`>= 2024-12-14`) | 1 | 0 | 1 | `repos/rust-vmm.md` |
| `rust-vmm-xen` | `virtio-pvh` | `96695ad216` | 86 (`>= 2024-12-14`) | 0 | 0 | 0 | `repos/rust-vmm-xen.md` |
| `vhost` | `main` (Qubes on `xen-frontend`) | `2a8b867a59` / `479090d4` | 87 human + 24 bot (`>= 2024-12-14`) | 0 | 0 | 0 | `repos/vhost.md` |
| `xen` | `dev-qubes` | `119f9b8f47` | 2,958 (`>= 2024-12-14`; top 56 Qubes stack) | 0 | 0 | 0 | `repos/xen.md` |

## Data Availability & Notes

- **PR datasets:** All 14 `prs/<repo>.done` and `prs/<repo>.jsonl` files completed (`51` PRs total: `45` merged human PRs, `5` closed-unmerged human PRs, `1` excluded self-submission `QubesOS/rust-vmm#1`). Zero PR datasets were missing.
- **Zero-PR repositories (7):** `panic_report`, `qubes-system76-firmware`, `qubes-vhost-frontend`, `rust-vmm-xen`, `vhost`, `xen`, and (after excluding our own open PR `#1`) `rust-vmm`. These are upstream forks/mirrors or newly created preview repositories where work is committed directly or upstreamed to the parent repository.
- **Zero-commit-in-window repositories (4):** `qubes-g2g-report`, `qubes-remote-support`, `qubes-screenshot-helper`, and `qubes-system76-firmware` (`master`) had no commits on their default branch since `2024-12-14`; their guides report both the `0` window count and full-history statistics (plus `origin/main` packaging on `qubes-system76-firmware`).
- **Computed data files:**
  - `data/git_commits.json` and `data/git_commits.csv`: bot-filtered git commit statistics across all 14 repositories.
  - `data/pr_stats.json` and `data/pr_stats.csv`: bot- and AI-filtered PR description and review statistics across all 14 repositories.
  - `data/code_metrics.json`: line length, indentation, and quote measurements for small-tool source files.
