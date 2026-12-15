# STYLE-PACKAGING-USERLAND Summary

## Coverage

All **23 / 23** repositories were cloned anonymously from `QubesOS/<repo>` (default branch `main`), inspected line by line across specs, Debian packaging, patches, scripts, Makefiles, `.qubesbuilder`, `.gitlab-ci.yml`/`.travis.yml`, and shared `QubesOS/qubes-continuous-integration` templates (`47b178b862fb`), and analyzed with **23 / 23** completed GitHub PR datasets (`STYLE-DATA-20261214/prs/<repo>.jsonl` + `.done`).

No repository code or PR dataset was missing. Seven repositories genuinely have zero pull requests on GitHub (all commits pushed directly to `main`), and 15 repositories had zero commits in the two-year window (`--since=2024-12-14 --no-merges`), so both the 2-year window and full-history statistics are recorded in `data/` and each guide.

| Repository | HEAD (`main`) | Commits (2y / all) | PRs (merged / closed / open) | Substantive reviews / total | Active status | Guide |
|---|---|---:|---:|---:|---|---|
| `qubes-libwnck3` | `3e03c72f13b0` | 0 / 5 | 0 / 0 / 0 | 0 / 0 | R4.2, R4.3 | `repos/qubes-libwnck3.md` |
| `qubes-linux-gbulb` | `a793b63b2224` | 4 / 46 | 12 / 2 / 0 | 0 / 9 | R4.2, R4.3 (F42+/forky+ off) | `repos/qubes-linux-gbulb.md` |
| `qubes-linux-scrypt` | `b7f2734acc08` | 2 / 39 | 12 / 0 / 0 | 10 / 13 | R4.2, R4.3 | `repos/qubes-linux-scrypt.md` |
| `qubes-openssh` | `0a813e44b3b6` | 0 / 3 | 0 / 0 / 0 | 0 / 0 | R4.2 only | `repos/qubes-openssh.md` |
| `qubes-python-cffi` | `376e56ed8894` | 0 / 10 | 5 / 1 / 0 | 1 / 5 | Legacy (`jessie`, `.qubesbuilder: {}`) | `repos/qubes-python-cffi.md` |
| `qubes-python-daemon` | `c3a11be88de9` | 0 / 1 | 0 / 1 / 0 | 1 / 1 | Retired (R4.0/Travis, COPR) | `repos/qubes-python-daemon.md` |
| `qubes-python-fido2` | `66d505ea7288` | 4 / 8 | 2 / 0 / 0 | 0 / 1 | R4.2, R4.3 (Debian only) | `repos/qubes-python-fido2.md` |
| `qubes-python-hid` | `d4a75b0bd3ba` | 0 / 12 | 6 / 1 / 0 | 1 / 5 | Legacy (`stretch`, `.qubesbuilder: {}`) | `repos/qubes-python-hid.md` |
| `qubes-python-lockfile` | `c5d611be1bd3` | 0 / 1 | 0 / 0 / 0 | 0 / 0 | Retired (R4.0/Travis) | `repos/qubes-python-lockfile.md` |
| `qubes-python-looseversion` | `a6913740758b` | 0 / 3 | 0 / 0 / 0 | 0 / 0 | R4.1/R4.2 CI (`R4.3.0` tag, Debian) | `repos/qubes-python-looseversion.md` |
| `qubes-python-objgraph` | `9fdb1e06a6d4` | 2 / 33 | 8 / 1 / 0 | 4 / 11 | R4.2, R4.3 | `repos/qubes-python-objgraph.md` |
| `qubes-python-panflute` | `727de1e6ccd5` | 0 / 10 | 3 / 0 / 0 | 0 / 2 | R4.1/R4.2 CI (`R4.3.0` tag) | `repos/qubes-python-panflute.md` |
| `qubes-python-qasync` | `e45b762f3e1a` | 0 / 19 | 7 / 0 / 0 | 0 / 4 | R4.3 (RPM + Deb) | `repos/qubes-python-qasync.md` |
| `qubes-python-quamash` | `7629d80fa3de` | 0 / 6 | 4 / 1 / 0 | 0 / 0 | Retired (R4.1/Travis; see `qasync`) | `repos/qubes-python-quamash.md` |
| `qubes-python-u2flib-host` | `6e33113db7f0` | 0 / 39 | 13 / 1 / 0 | 0 / 11 | Legacy R4.1/R4.2 (see `fido2`) | `repos/qubes-python-u2flib-host.md` |
| `qubes-python-xcffib` | `09c10f07c1e0` | 0 / 34 | 14 / 0 / 0 | 0 / 6 | Legacy (`vm-buster`) | `repos/qubes-python-xcffib.md` |
| `qubes-salt` | `122ad678634b` | 21 / 72 | 14 / 0 / 2 | 21 / 27 | R4.3 (RPM + Deb) | `repos/qubes-salt.md` |
| `qubes-xfce4-screensaver` | `adabecf721d9` | 6 / 6 | 0 / 0 / 0 | 0 / 0 | R4.3 (pure builderv2) | `repos/qubes-xfce4-screensaver.md` |
| `qubes-xfdesktop` | `4f22c589b49c` | 0 / 3 | 0 / 0 / 0 | 0 / 0 | R4.2, R4.3 | `repos/qubes-xfdesktop.md` |
| `qubes-xorg-x11-drv-amdgpu` | `f986a077e646` | 0 / 4 | 1 / 0 / 0 | 0 / 1 | R4.1/R4.2 only | `repos/qubes-xorg-x11-drv-amdgpu.md` |
| `qubes-xorg-x11-drv-intel` | `3e695b4d5761` | 0 / 11 | 2 / 0 / 0 | 0 / 1 | R4.0-R4.2 only | `repos/qubes-xorg-x11-drv-intel.md` |
| `qubes-xorg-x11-drv-libinput` | `1f442e1baaee` | 2 / 2 | 0 / 0 / 0 | 0 / 0 | R4.3 + `devel` (pure builderv2) | `repos/qubes-xorg-x11-drv-libinput.md` |
| `qubes-xorg-x11-server` | `4578e5786206` | 5 / 11 | 1 / 0 / 0 | 0 / 4 | R4.3 host + VM (pure builderv2) | `repos/qubes-xorg-x11-server.md` |
| **Total (23 repos)** | — | **46 / 378** | **104 / 8 / 2** | **38 / 101** | **13 active / 10 legacy-retired** | **23 guides** |

## Key Findings

- **No Qubes linters or unit-test runners:** 0 of 23 repos carry linter configs or include `common.yml` (`.lint`/`.shellcheck`). CI runs `qubes-builderv2` fetch/build/install/reprotest only (20 repos) or obsolete `.travis.yml` (3 repos).
- **Packaging norms missing from general skills:** RPM specs live at repository root (never `rpm_spec/`); Debian packaging lives under `debian-pkg/debian/` (8/9; only `qubes-python-hid` uses top-level `debian/`); none have `archlinux/`. Maintainers bump `rel` and `debian-pkg/debian/changelog` in dedicated `version X.Y-R` release commits (15/46 commits since 2024-12-14); PRs must not bump `rel`, `debian/changelog`, or RPM `Epoch:` (`qubes-salt#1`). Dual-target repos require keeping both RPM and Debian patches synced (`qubes-salt` duplicates shared patches verbatim; `qubes-linux-gbulb` and `qubes-python-u2flib-host` use `debian-quilt`).
- **PR length calibration:** Across 104 merged human PRs (0 bot/AI PRs in the dataset), median visible length is **3.0 words** (p75 **9.0**, max **91**; external contributors median **27 words**, p75 **27**), far below `qubes-description-quality`'s 150-word target. `FAMILY.md` section 3 proposes exact updates for `qubes-code-quality` (`SKILL.md` C0.6, C2.7, C2.3, C3.1, C4.1, C4.4, C5.1; `references/repos.md`) and `qubes-description-quality` (`SKILL.md` D2.2).

## Deliverables

- `repos/<repo>.md` (23 files, each <= 58 lines, all 9 required sections)
- `FAMILY.md` (shared family norms, 23-repo comparison table, 9 general-skill corrections with replacement text)
- `data/git_stats.{csv,json}`, `data/pr_stats.{csv,json}`, `data/repo_packaging_matrix.{csv,json}`
- `SUMMARY.md`
- `STATUS` (`done`)
