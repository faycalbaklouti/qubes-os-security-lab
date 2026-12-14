# qubes-meta-packages

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c meta-packages -d host-fc41 -d vm-fc41 -d vm-bookworm -d vm-archlinux package fetch prep build` |
| Lint | none in CI |
| Reuse | the marker-based `pacman.conf` helpers, `systemd-run ... \|\| :` for RPM-database key operations in scriptlets, manifests for every distribution in step |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Multi-distro meta-package and repository-definition repository shipping `qubes-dom0-meta-packages`, `qubes-vm-dependencies`, `qubes-vm-recommended`, `qubes-vm-guivm`, `qubes-repo-contrib`, `qubes-repo-devel`, and `qubes-distro-keys` across dom0 RPM, Fedora/CentOS VM RPM, Debian/Ubuntu DEB, and Arch Linux packages.

## 2. Code style

- **Shared install Makefile (`repos/Makefile`, 60 lines):** `SHELL = /bin/bash`, tab-indented targets (`install-vm-debian`, `install-keys`, `install-dom0`, `install-vm-fedora`, etc.). Detects distro codename from `/etc/fedora-release`, `/etc/os-release`, or `/etc/debian_version` (`lines 3-17`). Dearmors APT keyrings to `.pgp` (`lines 28-38`, commit `debian: rename keyring from .gpg to .pgp`) and keeps `.gpg` symlinks for compatibility (`line 34`).
- **RPM specs (`rpm_spec/qubes-{dom0,vm}-meta-packages.spec.in`):** `BuildArch: noarch`. Uses RPM boolean rich dependencies (`(pipewire-qubes if pipewire-pulseaudio)`, `qubes-vm-meta-packages.spec.in:36-40`). Uses `systemd-run ... || :` in `%postun`/`%posttrans` (`lines 132-147`) so transactions never fail if `systemd` is absent (`rpm: don't fail transaction if systemd is not there`).
- **Debian (`debian/rules`, `debian/control`, `debian/*.install`):** `debian/rules:20-36` dynamically sets `substvars` (`qubessalt:Depends`, `pulse:Depends`, `notify:Depends`) per codename (`DIST`).
- **Arch Linux (`archlinux/PKGBUILD.in`, `PKGBUILD-repo*.install`):** 4-space indentation, `arch=("any")` (`PKGBUILD.in:7`), split `package_*()` functions (`lines 14-70`), and marker-based `pacman.conf` edit helpers (`PKGBUILD-repo.install:1-30`).

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`, and `r4.3/gitlab-vm.yml` (Fedora, Debian, Arch Linux, Ubuntu builds and install checks).
- Local builds via `qubes-builderv2`:
  ```sh
  ./qb -c meta-packages -d host-fc41 -d vm-fc41 -d vm-bookworm -d vm-archlinux package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-14` builds `rpm_spec/qubes-dom0-meta-packages.spec` (`host/rpm`), `rpm_spec/qubes-vm-meta-packages.spec` (`vm/rpm`), `debian` (`vm/deb`), and `archlinux` (`vm/archlinux`).
- `version` (`4.4.0`, no `rel` file; RPM uses `Release: 1%{?dist}` and `@CHANGELOG@`) and `debian/changelog` track releases. Maintainers (`marmarek`, 10/10 recent bumps) bump `version` and `debian/changelog` in `version X.Y.Z` commits.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (38 human commits: 26 `Marek Marczykowski-Górecki`, 4 `3np`, 3 `Frédéric Pierret (fepitre)`, 3 `deeplow`; 0 excluded):
- **Subject length:** median 36.5 chars (43 non-bump), p90 52, max 65 (1 over 60), 0 trailing periods.
- **Prefixes:** 11/38 (28.9%) prefixed (`archlinux:`, `debian:`, `rpm:`, `arch:`), lowercase after colon. Unprefixed subjects use sentence case (`Add definition of contrib devel repository`) or `version X.Y.Z`.
- **Bodies & trailers:** 22/38 (57.9%) have a body (median 2 lines); 9 bare `QubesOS/qubes-issues#N`, 4 `Fixes`, 1 `Signed-off-by`. Median 2 files changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 93 PRs (77 merged human, 10 closed-unmerged human, 2 open human; 4 excluded: 2 bot/ghost, 2 `hippalectryon-0`):
- **Length:** Median 3 visible words, p75 12, max 111; 23/77 (29.9%) empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#91](https://github.com/QubesOS/qubes-meta-packages/pull/91) (`marmarek`, 40w): explains why `qubes-notification-agent` belongs in `optdepends` on Arch to avoid conflicts.
  - [#83](https://github.com/QubesOS/qubes-meta-packages/pull/83) (`deeplow`, 27w): "Upon uninstalling qubes-contrib-rpm the key file would get removed, but the key remain in the RPM database."
  - [#81](https://github.com/QubesOS/qubes-meta-packages/pull/81) (`3nprob`, 26w): explains why Arch build logs required `GPL-2.0-or-later` instead of `GPL`.
- **Closed-unmerged patterns:** Misusing conditional deps to gut `qubes-vm-recommended` ([#78](https://github.com/QubesOS/qubes-meta-packages/pull/78), [#79](https://github.com/QubesOS/qubes-meta-packages/pull/79)), adding redundant packages already pulled in by `network-manager` ([#66](https://github.com/QubesOS/qubes-meta-packages/pull/66)), targeting EOL releases ([#47](https://github.com/QubesOS/qubes-meta-packages/pull/47)), or incomplete distro ports ([#36](https://github.com/QubesOS/qubes-meta-packages/pull/36)).

## 7. What reviewers ask for

- **Keep `%files` and distro packaging manifests synced:** "You need to remove comps file from the `%files` section in spec too." ([#73](https://github.com/QubesOS/qubes-meta-packages/pull/73))
- **Verify real install/upgrade/remove solver behavior:** `marmarek` tested `Recommends: xfce4-notifyd` vs rich deps and Arch PipeWire upgrades ([#69](https://github.com/QubesOS/qubes-meta-packages/pull/69), [#75](https://github.com/QubesOS/qubes-meta-packages/pull/75)).
- **Defer RPM DB key operations out of `%post`/`%postun`:** "the rpmdb is locked when package is installed." ([#50](https://github.com/QubesOS/qubes-meta-packages/pull/50), [#83](https://github.com/QubesOS/qubes-meta-packages/pull/83))
- **Do not drop required Debian deps globally to work around one distro:** `marmarek` rejected removing `qubes-mgmt-salt-vm-connector` across all Debian releases for Focal ([#46](https://github.com/QubesOS/qubes-meta-packages/pull/46)).
- **OpenPGP commit signing & UX fit:** `marmarek` reminds repeat contributors to sign commits ([#81](https://github.com/QubesOS/qubes-meta-packages/pull/81)) and rejects putting Admin-API-only `qvm-*` tools in ordinary VMs (counterexample [#86](https://github.com/QubesOS/qubes-meta-packages/pull/86)).

## 8. Avoid

- Updating a VM dependency or repository key for only one distribution (RPM/Debian/Ubuntu/Arch) without checking the sibling manifests (`rpm_spec/`, `debian/`, `archlinux/`, `repos/Makefile`).
- Writing `%post`/`%postun` scriptlets that fail an offline/container RPM install when `systemd` is not running (append `|| :`, `qubes-vm-meta-packages.spec.in:135`).
- Bumping `version` or `debian/changelog` in a non-release PR.

## 9. Sources

- Commit read: `df1b8331515c` (`main`, 2026-10-15)
- PR dataset:  (93 PRs; 77 merged human, 10 closed-unmerged human; 4 excluded)
- Upstream repo: https://github.com/QubesOS/qubes-meta-packages
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host,vm}.yml`)
