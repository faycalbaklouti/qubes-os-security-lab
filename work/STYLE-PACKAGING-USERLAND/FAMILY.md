# Userland packaging family style guide

This guide covers the 23 Qubes OS repositories that package upstream userland software (Python libraries, X.org server and drivers, Xfce/GNOME desktop components, OpenSSH, and Salt):

`qubes-libwnck3`, `qubes-linux-gbulb`, `qubes-linux-scrypt`, `qubes-openssh`, `qubes-python-cffi`, `qubes-python-daemon`, `qubes-python-fido2`, `qubes-python-hid`, `qubes-python-lockfile`, `qubes-python-looseversion`, `qubes-python-objgraph`, `qubes-python-panflute`, `qubes-python-qasync`, `qubes-python-quamash`, `qubes-python-u2flib-host`, `qubes-python-xcffib`, `qubes-salt`, `qubes-xfce4-screensaver`, `qubes-xfdesktop`, `qubes-xorg-x11-drv-amdgpu`, `qubes-xorg-x11-drv-intel`, `qubes-xorg-x11-drv-libinput`, `qubes-xorg-x11-server`.

Every per-repository file under `repos/<repo>.md` gives that repository's exact files, CI templates, commit numbers, and PR history, and points here for the rules shared across the family.

## 1. What holds across this family

### Purpose and lifecycle
These repositories do not contain Qubes applications. They package upstream tarballs (from Fedora SRPMs, Debian source packages, PyPI, X.org, Xfce, GNOME, OpenBSD, Tarsnap, or Salt) so Qubes OS can ship either a newer upstream release or a targeted backport/quirk patch for dom0 or VMs. Before preparing any change, check whether the repository is still active on Qubes OS 4.3 (`.gitlab-ci.yml` and `.qubesbuilder`) and whether the fix belongs upstream (Fedora, Debian, or the upstream project) rather than as a downstream Qubes patch. Several repositories exist only until distributions catch up and are then disabled per distro (`qubes-linux-gbulb` disabled Fedora 42+ in `ec33a09` and Debian forky+ in `a65b326`).

### Code and patch style
- **Zero linter configs, zero Qubes lint CI:** None of the 23 repositories contain `.pylintrc`, `pyproject.toml`, `setup.cfg`, `.clang-format`, `.flake8`, or `.shellcheckrc`, and none include `common.yml` (`.lint` or `.shellcheck`) in `.gitlab-ci.yml`.
- **Follow upstream style inside patches:** Patch files modify upstream C, Cython, or Python trees (X.org C, Xfce/GTK C with space before `(`, GNOME/libwnck GNU-style C, Salt Python, OpenSSH C). Match the upstream file's formatting and idioms, not Qubes's PEP 8 / `black -l80` rules.
- **Patch format:** Prefer `git format-patch` patches (`0001-*.patch`, `0002-*.patch`) with `From:`, `Date:`, `Subject:`, a brief body explaining why the patch is needed, and an upstream issue/MR URL or `(cherry picked from commit <sha>)` line (`qubes-xfce4-screensaver/0001-*.patch`, `qubes-xorg-x11-server/0001-Xephyr-*.patch`, `qubes-salt/0001-*.patch`). Plain unified diffs (`diff -u`) appear only for short packaging tweaks (`setup-cfg.patch`, `contextvars.patch`) or inherited Fedora/Debian patches. Apply patches in RPM specs with `%autosetup -p1` unless an inherited spec already uses manual `%patchN` lines.
- **Do not reformat imported files:** Fedora specs, Debian `rules`/`control` files, and imported helper scripts (`driver-abi-rebuild.sh`, `xvfb-run.sh`, `sshd-keygen`, `ssh-host-keys-migration.sh`, `salt-*` init scripts, `make-git-snapshot.sh`) carry pre-existing `shellcheck` warnings and upstream formatting. Keep diffs minimal so future SRPM/Debian re-imports stay clean.

### Untrusted input and source verification
In this family, the untrusted input boundary is fetching upstream tarballs and metadata from external servers:
- **Qubes Builder v2 (`.qubesbuilder`):** Pin every entry in `source.files` with a checked-in `sha512:` file (standard for Fedora/X.org/Xfce/GNOME/Salt/OpenSSH-subtarball), `sha256:` file (PyPI packages and `scrypt`), or detached OpenPGP `signature:` verified against checked-in `pubkeys:` (`qubes-openssh` with `gpgkey-736060BA.gpg`, `qubes-python-fido2` with `debian-pkg/debian/upstream/signing-key.asc`). Always use HTTPS URLs (`qubes-xfdesktop` `ee09eac`). When bumping PyPI hashes, cross-checking against another distribution's `.dsc` or signature (as in `qubes-python-objgraph#5`) adds independent assurance.
- **Legacy v1 `Makefile` (where still present):** Download to `$@$(UNTRUSTED_SUFF)` (`.UNTRUSTED`/`.untrusted`) or `downloads.UNTRUSTED/`, verify with `sha512sum --status -c`, `sha256sum --strict --status -c`, or `gpgv --keyring` (never `gpg` for signature verification; `qubes-linux-scrypt/Makefile:40`), and rename to `$@` only after verification succeeds.

### CI and local verification
- **GitLab CI (20 of 23 repos):** Includes only `QubesOS/qubes-continuous-integration` release templates (`/r4.3/gitlab-base.yml`, `gitlab-host.yml`, `gitlab-vm.yml`, `gitlab-vm-fedora.yml`, `/devel/gitlab-host.yml`, or older `/r4.1/` and `/r4.2/` equivalents). Each pipeline runs four stages via `qubes-builderv2`:
  1. `sources`: `gitlab-preparev2` -> `./qb -o +components+<comp> -c <comp> package fetch`
  2. `build`: `gitlab-buildv2` -> `./qb -o +components+<comp> -c <comp> -d <dist> package build`
  3. `install`: `gitlab-installv2` (clean container install with `dnf -y install --allowerasing` or `apt-get -y install`)
  4. `repro`: `gitlab-reprotestv2` (`reprotest` with `allow_failure: true`)
- **Legacy Travis CI (3 of 23 repos):** `qubes-python-daemon`, `qubes-python-lockfile`, and `qubes-python-quamash` carry only obsolete `.travis.yml` files and no `.qubesbuilder`.
- **Unit tests (`%check` / `dh_auto_test`):** None of the 23 repos have a Qubes `./run-tests` runner. Only two active R4.3 RPM specs run `%check` unconditionally (`qubes-linux-gbulb` runs `%tox`; `qubes-salt` runs `%pyproject_check_import -t`). Three other specs have conditional/disabled `%check` (`qubes-openssh` requires `--with check`, `qubes-python-objgraph` skips F41+, `qubes-python-u2flib-host` comments it out), and `qubes-python-lockfile` has obsolete `nosetests-3.6`. On Debian, `qubes-salt`, `qubes-python-looseversion`, and `qubes-python-xcffib` disable build-time tests (`DEB_BUILD_OPTIONS` `nocheck` / `PYBUILD_DISABLE=test`), while `qubes-python-fido2`, `qubes-linux-gbulb`, `qubes-python-qasync`, `qubes-python-u2flib-host`, and `qubes-python-cffi` run `pybuild` tests during build.
- **Standard local verification command (from `qubes-builderv2`):**
  ```sh
  ./qb -c <component-without-qubes-prefix> -d <dist> package fetch prep build
  ```
  where `<dist>` matches `.qubesbuilder` (`host-fc41`, `vm-fc43`, `vm-fc44`, `vm-bookworm`, `vm-trixie`, `vm-noble`). Confirm patches apply cleanly, the built package installs in a clean target environment, and the packaged software works end to end on Qubes OS 4.3.

### Packaging layout and version/changelog ownership
- **RPM specs live at repository root** (`<pkg>.spec.in` or `<pkg>.spec`), never under `rpm_spec/`. Modern repos use `<pkg>.spec.in` with `Version: @VERSION@`, `Release: @REL@%{?dist}`, and `%changelog` followed by `@CHANGELOG@`, backed by single-line `version` and `rel` files at repo root.
- **Debian packaging lives under `debian-pkg/debian/`** in 8 of 9 Debian-enabled repos, with repo-root symlink `debian -> debian-pkg/debian` in 7 repos (`qubes-python-cffi` omits the symlink; `qubes-python-hid` uses top-level `debian/`).
- **No Arch Linux packaging** exists in any of the 23 repos.
- **Pure builderv2 trend (2024-2026):** Newer R4.3 repos (`qubes-xfce4-screensaver`, `qubes-xorg-x11-drv-libinput`, `qubes-xorg-x11-server`) omit legacy `Makefile` and `Makefile.builder` completely and rely solely on `.qubesbuilder`. Do not re-add v1 Makefiles to them.
- **Never bump RPM `Epoch:`:** Setting `Epoch:` permanently forces Qubes to maintain a downstream package even after Fedora releases a fix (`qubes-salt#1`).
- **Who bumps `version`, `rel`, and `debian-pkg/debian/changelog`:** Maintainers bump `rel` and prepend `debian-pkg/debian/changelog` in dedicated release commits (`version X.Y-R`, 15 of 46 commits since 2024-12-14 and 72 of 378 all-time) right before tagging `vX.Y-R`. External PRs fixing a bug, adding a patch, updating keys, or enabling a distro target must **not** touch `rel` or `debian-pkg/debian/changelog` (`qubes-python-fido2#1` updated only `signing-key.sh` and `signing-key.asc`, followed by Marek's `version 1.1.2-3`). Only an upstream version-bump PR updates `version` and swaps the checksum file, still leaving `rel` and `debian/changelog` to the maintainer.

### Commit norms (measured across all 23 repos)
- **Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`):** 46 commits across 8 active repos (15 repos had 0 commits in this window); **46/46 (100%) authored by Marek Marczykowski-Górecki**.
  - Subject length: median **17 chars**, p90 **38.5 chars** (excluding 15 `version X.Y-R` release commits: median **25 chars**, p90 **40 chars**).
  - Prefixes: only **5/46 (10.9%)** use a prefix (`ci:` 3, `rpm:` 2). Plain capitalized imperative subjects (`Update to 3007.15`, `Build for F45 too`, `Backport fixes for ...`, `Disable building on F42+`) are the norm. Zero trailing periods.
  - Bodies: **19/46 (41.3%)** have a body, typically 1-4 lines stating why, plus a bare `QubesOS/qubes-issues#N` line (6 commits), `Fixes QubesOS/qubes-issues#N` (1 commit), or an upstream issue/MR/commit URL.
- **All-time (`--no-merges`):** 378 commits across 23 repos (Marek 266 / 70.4%, Frédéric Pierret 89 / 23.5%, Demi Marie Obenour 11 / 2.9%, others 12 / 3.2%).
  - Subject length: median **24 chars**, p90 **45 chars** (excluding 72 `version` commits: median **27 chars**, p90 **47.5 chars**).
  - Prefixes: **80/378 (21.2%)**, led by historical `travis:` (33), `rpm:` (12), `debian:` (11), `ci:` (8), `.qubesbuilder:` (7).
  - Bodies: **130/378 (34.4%)**; trailers include `Fixes` (10), `See` (3), `Signed-off-by` (1). Zero `fixup!` commits.

### PR descriptions (measured across all 23 repos, 100% dataset coverage)
- **Population (`data/pr_stats.json`):** 114 total PRs across the 23 repos (7 repos had 0 PRs: `qubes-libwnck3`, `qubes-openssh`, `qubes-python-lockfile`, `qubes-python-looseversion`, `qubes-xfce4-screensaver`, `qubes-xfdesktop`, `qubes-xorg-x11-drv-libinput`). Zero bot or AI-generated PRs appeared in the dataset. Of the 114 human PRs: **104 merged**, **8 closed-unmerged**, **2 open** (`qubes-salt#14`, `#16`).
- **Length (merged human PRs, n = 104):**
  - Overall: median **3.0 visible words**, p75 **9.0 words** (min 0, max 91). 38/104 (36.5%) have empty bodies, 32/104 (30.8%) include an issue/PR reference (5 with `Fixes`/`Closes`), 5/104 mention testing/building, 3/104 use bullets, **0/104 use headings, fenced code blocks, or `<details>` folds**.
  - Maintainers (`MEMBER`/`OWNER`, n = 89): median **3 words**, p75 **6 words**, 38/89 (42.7%) empty.
  - External contributors (n = 15): median **27 words**, p75 **27.0 words** (min 3, max 91), 0/15 empty — 1 to 3 plain sentences stating why the change is needed plus an upstream or `qubes-issues` link.
- **Representative merged PRs:**
  - [qubes-salt#9](https://github.com/QubesOS/qubes-salt/pull/9) (11 words): "RPM packaging based on salt-3007.1-1.fc42.src. Debian adjusted manually."
  - [qubes-python-fido2#1](https://github.com/QubesOS/qubes-python-fido2/pull/1) (18 words, external): "Update the list of keys for Yubico developers who are currently releasing code" plus `Fixes` link.
  - [qubes-python-xcffib#4](https://github.com/QubesOS/qubes-python-xcffib/pull/4) (25 words): "to disable tests in Python build we need to use `PYBUILD_DISABLE`."
  - [qubes-linux-scrypt#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1) (91 words, longest merged PR in the family): "All the patches we were using locally made it into this release, so we can drop them now."
- **What closed-unmerged PRs had in common (n = 8):**
  - **Superseded CI/distro migrations (6/8):** `qubes-linux-gbulb#1`, `#4`, `qubes-python-cffi#1`, `qubes-python-hid#2`, `qubes-python-quamash#1` (`travis: switch to xenial` superseded by `bionic`, or older CentOS attempts), and `qubes-python-u2flib-host#12` (superseded by direct commit).
  - **Retired build channel (1/8):** [qubes-python-daemon#1](https://github.com/QubesOS/qubes-python-daemon/pull/1) closed because Qubes moved missing CentOS Python packages to COPR ("We use COPR repo for building CentOS with missing python packages.").
  - **Partially cherry-picked into maintainer's own update (1/8):** [qubes-python-objgraph#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5) ("I've picked parts of it into my commits.").

### Review culture (measured across all 23 repos)
Of 101 human PR comments/reviews across all 23 repos, **63 (62.4%)** are bare CI trigger commands (`PipelineRetry` / `PipelineRefresh`) and **38 (37.6%)** are substantive discussion/review items. Recurring maintainer requests and rejection signals:
1. **No RPM `Epoch:` bumps (packaging):** On [qubes-salt#1](https://github.com/QubesOS/qubes-salt/pull/1), marmarek objected to `Epoch:` ("I don't like setting epoch here. It would force us to maintain this package for quite some time").
2. **Real builder + live runtime testing (tests):** On [qubes-salt#13](https://github.com/QubesOS/qubes-salt/pull/13), marmarek verified live Salt states rather than only direct commands ("calling it via `pkg` _state_ doesn't"); on [qubes-salt#14](https://github.com/QubesOS/qubes-salt/pull/14), he coordinated SecureDrop Workstation openQA checks before a major bump ("Is there an easy way to test SD Workstation with it ahead of the time?"). By contrast, external PR [qubes-salt#16](https://github.com/QubesOS/qubes-salt/pull/16) admitting "i haven't tested this with a qubesbuilder qube yet" sits unmerged.
3. **Source verification & keyring globs (security/packaging):** On [qubes-linux-scrypt#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1), marmarek checked OpenPGP signatures and caught broken Makefile keyring globs ("key importing is wrong, since you've renamed key files").
4. **Empty `.qubesbuilder` / target coverage (packaging):** On [qubes-python-cffi#6](https://github.com/QubesOS/qubes-python-cffi/pull/6) and [qubes-python-hid#7](https://github.com/QubesOS/qubes-python-hid/pull/7), marmarek immediately flagged `.qubesbuilder: {}` (".qubesbuilder is empty here?"). On [qubes-python-u2flib-host#7](https://github.com/QubesOS/qubes-python-u2flib-host/pull/7), a contributor had to follow up after missing Fedora ("my original patch was not included in fedora builds.").
5. **Rejection signals:** Submitting to a retired/COPR-superseded repo (`qubes-python-daemon#1`), opening an untested patch without `qubes-builderv2` verification (`qubes-salt#16`), introducing an RPM `Epoch:`, breaking source/keyring verification, or patching only one packaging tree in a dual RPM+Debian repo.

## 2. Where the repositories differ

| Repository | Active CI | Builder | Targets | Source check | `%check` / deb tests | Patches | Special traits |
|---|---|---|---|---|---|---|---|
| `qubes-salt` | R4.3 | v2 + v1 | RPM + Deb | `sha512` (GPG commented) | `%pyproject_check_import -t`; deb `nocheck` | 6 shared + 5 deb-only | Shared patches duplicated verbatim at root and `debian-pkg/debian/patches/` |
| `qubes-xorg-x11-server` | R4.3 | v2 only | RPM (host+vm) | `sha512` | none | 7 (incl. 2 Qubes) | Meson, `%undefine _hardened_build`, empty main `%files`, ABI macros, `xvfb-run.sh` |
| `qubes-xfce4-screensaver` | R4.3 | v2 only | RPM (host) | `sha512` | none | 3 upstream backports | Pure builderv2, autotools, removes D-Bus service conflict |
| `qubes-xorg-x11-drv-libinput` | R4.3 + devel | v2 only | RPM (host) | `sha512` | none | 1 Fedora HiDPI | Only repo with `/devel/` CI; pure builderv2; `71-libinput-overrides-wacom.conf` |
| `qubes-xfdesktop` | R4.2, R4.3 | v2 + v1 | RPM (host-fc41+vm) | `sha512` | none (`desktop-file-validate`) | 0 | Disables `vm-fc37`/`vm-fc38`; inline `sed` in `%prep` |
| `qubes-libwnck3` | R4.2, R4.3 | v2 + v1 | RPM (host+vm-fc) | `sha512` | none | 8 (1 Qubes ARGB fix) | Meson; Qubes `libwnck-cairo-argb.patch` uses `Author:` header |
| `qubes-linux-gbulb` | R4.2, R4.3 | v2 + v1 | RPM + Deb | `sha256` | `%tox`; deb `pybuild` | 1 (`setup-cfg.patch`, deb-only) | Disabled on F42+ and Debian forky+; `debian-quilt` + `series-debian.conf` |
| `qubes-linux-scrypt` | R4.2, R4.3 | v2 + v1 | RPM (host+vm) | `sha256` (v2) / `gpgv`+`sha256` (v1) | none | 0 | Carries 5 `tarsnap-signing-key-*.asc` files; v1 uses `gpgv` |
| `qubes-python-fido2` | R4.2, R4.3 | v2 + v1 | Deb only (`bookworm`, `trixie`) | GPG `.sig` + `signing-key.asc` | deb `pybuild` | 0 | Only active repo using GPG signature verification in `.qubesbuilder`; `signing-key.sh` |
| `qubes-python-objgraph` | R4.2, R4.3 | v2 + v1 | RPM (host+vm) | `sha256` | `setup.py test` if `fedora < 41` | 0 | Legacy `%py3_build`; builds Sphinx `-doc` subpackage |
| `qubes-python-qasync` | R4.3 | v2 + v1 | RPM + Deb (`vm-jammy` off) | `sha256` | none in RPM; deb `pybuild` | 0 | Modern `%pyproject_wheel` + `poetry-core` |
| `qubes-python-looseversion` | R4.1, R4.2 (`R4.3.0` tag) | v2 + v1 | Deb only (`bookworm`, `trixie`) | `sha256` | deb `nocheck` | 0 | No `rel` file; `#/python-looseversion-@VERSION@.tar.gz` URL fragment |
| `qubes-python-panflute` | R4.1, R4.2 (`R4.3.0` tag) | v2 + v1 | RPM (host+vm) | `sha256` | none | 0 | Static `.spec` (no `.spec.in`, no `version`/`rel`, hardcoded version) |
| `qubes-openssh` | R4.2 | v2 + v1 | RPM (host) | GPG `.asc` + `sha512` (pam) | `--with check` only | 65 Fedora | Hardcodes `%global openssh_rel 11` instead of `@REL@`; 1 Qubes dep tweak |
| `qubes-xorg-x11-drv-amdgpu` | R4.1, R4.2 | v2 + v1 | RPM (host) | `sha512` | none | 8 upstream | R4.2-era; `%undefine _hardened_build`; patch numbering skips `0008` |
| `qubes-xorg-x11-drv-intel` | R4.0-R4.2 | v2 + v1 | RPM (host) | `sha512` (`ftp.qubes-os.org`) | none | 2 | Static 530-line `.spec` (no `version`/`rel`); `make-git-snapshot.sh` |
| `qubes-python-u2flib-host` | R4.1, R4.2 | v2 + v1 | RPM + Deb (`buster`, `bullseye`) | `sha256` | RPM commented; deb `pybuild` | 10 root + 1 deb | Superseded by `python-fido2`; static `%changelog` in `.spec.in`; `debian-quilt` |
| `qubes-python-xcffib` | R4.1, R4.2 | v2 + v1 | Deb (`vm-buster`) | `sha256` | deb `nocheck` | 0 | Has unused `python-xcffib.spec.in`; `.qubesbuilder` builds only `vm-buster` |
| `qubes-python-cffi` | R4.1, R4.2 | empty `{}` + v1 (`jessie`) | Deb only | vendored `.orig`/`.dsc` | `pytest` + autopkgtest | 2 deb | Legacy jessie-backports import; `gen-backend-versions.py`; no `debian` symlink |
| `qubes-python-hid` | R4.1, R4.2 | empty `{}` + v1 (`stretch`) | Deb only | vendored C/Cython in git | none | 1 deb (DEP-3) | Only repo with full upstream C/Cython source (`hid.pyx`, `hidapi/`); top-level `debian/` |
| `qubes-python-daemon` | Travis (R4.0) | v1 (`centos7`) | RPM only | `sha512` | none | 0 | Retired (COPR replaced it, `#1`); `Makefile:11` typo prints "Wrong SHA256" |
| `qubes-python-lockfile` | Travis (R4.0) | v1 (`centos7`) | RPM only | `md5` | `nosetests-3.6` | 0 | Legacy CentOS 7; only `.md5` repo; no `rel`; same `Makefile:11` typo |
| `qubes-python-quamash` | Travis (R4.1) | v1 only | RPM only | vendored `.tar.gz` | none | 0 | Superseded by `qubes-python-qasync`; static `.spec`, empty `%changelog`, `PyQt4` |

## 3. Gaps and corrections for the installed general skills

Each item below names an exact place where `qubes-code-quality` (`SKILL.md`, `references/repos.md`) or `qubes-description-quality` (`SKILL.md`) is wrong, missing something, too strict, or too loose for these 23 repositories, with evidence and exact proposed replacement text.

### 3.1 `qubes-code-quality/SKILL.md` C0.6 (missing lifecycle and upstream-first packaging gate)
- **Problem:** C0.6 covers XSA/point releases and Mirage issue-first, but does not tell contributors to check whether a userland packaging repo is still active in R4.3/devel or whether a bug belongs upstream (Fedora, Debian, or the upstream project) rather than as a downstream Qubes patch.
- **Evidence:** 10 of 23 repos are inactive/retired for R4.3 (3 Travis-only R4.0/R4.1 repos including `qubes-python-daemon#1` superseded by COPR, 2 with `.qubesbuilder: {}`, 5 R4.1/R4.2-only repos), and active repos drop distros once distributions ship newer versions (`qubes-linux-gbulb` `ec33a09`, `a65b326`).
- **Proposed replacement text for C0.6:**
  > **C0.6 Not ours to patch.** Don't open PRs that apply XSA or other upstream patches Qubes takes from point releases, add unsupported features, or carry downstream workarounds for something maintainers are already upstreaming. In upstream-packaging repositories (`qubes-salt`, `qubes-xorg-*`, `qubes-xfce*`, `qubes-python-*`, `qubes-libwnck3`, `qubes-openssh`), first check `.gitlab-ci.yml` and `.qubesbuilder` to confirm the component is still built for the target Qubes release, and send non-Qubes bugs upstream to the project or distro instead of carrying a downstream patch unless Qubes needs an immediate backport. For projects that asked for issue-first (palainp's Mirage unikernels, and anyone who asks), file the issue and wait for a reaction. Follow the maintainers' preferred grouping and order.

### 3.2 `qubes-code-quality/SKILL.md` C2.1 & C2.2 (wrong lint/style assumption for upstream packaging)
- **Problem:** C2.1 requires Qubes PEP 8/C style and C2.2 mandates running `black`, `pylint`, `mypy`, and `shellcheck` with "no new warnings". Neither applies to upstream-packaging repos, where 0 of 23 repos include `.lint` or `.shellcheck`, patches modify upstream codebases, and imported Fedora/Debian scripts carry pre-existing `shellcheck` findings.
- **Evidence:** 0/23 repos have linter config files or `common.yml` in `.gitlab-ci.yml`; `shellcheck -e SC1117` reports 23 issues on `qubes-xorg-x11-server/driver-abi-rebuild.sh`, 8 on `qubes-xorg-x11-drv-intel/make-git-snapshot.sh`, 7 on `qubes-openssh/sshd-keygen`, 6 on `qubes-openssh/ssh-host-keys-migration.sh`, 4 on `qubes-xorg-x11-server/xserver-sdk-abi-requires`, and 2 on `qubes-linux-gbulb/debian-quilt`.
- **Proposed addition (new rule C2.7):**
  > **C2.7 Upstream-packaging repositories.** Packaging repos have no `.lint` or `.shellcheck` CI jobs. Code inside `.patch` files follows the *upstream* project's coding style and uses `git format-patch` headers with an upstream issue/commit reference. Never reformat imported Fedora `.spec` files, Debian `debian/` files, or vendor helper scripts just to satisfy `black` or `shellcheck`; keep diffs minimal against upstream packaging.

### 3.3 `qubes-code-quality/SKILL.md` C2.3 (missing upstream-source verification rule)
- **Problem:** C2.3 only covers the `untrusted_` prefix for cross-qube IPC, omitting how packaging repositories validate untrusted upstream tarballs and signing keys.
- **Evidence:** All 18 active/v2-fetched repos verify upstream tarballs via `.qubesbuilder` `source.files` (`sha512:`, `sha256:`, or `signature:` + `pubkeys:`); `qubes-linux-scrypt#1` caught broken keyring globs, `qubes-linux-scrypt/Makefile:40` mandates `gpgv` over `gpg`, and `qubes-python-objgraph#5` cross-checked PyPI hashes against Debian's `.dsc`.
- **Proposed addition (append to C2.3):**
  > In upstream-packaging repositories, never fetch or reference an unverified upstream tarball. Pin every `source.files` entry in `.qubesbuilder` with a checked-in `sha512:` or `sha256:` file (matching the repo's existing hash algorithm) or a detached OpenPGP `signature:` with checked-in `pubkeys:`. Where a legacy `Makefile` exists, download to a `.UNTRUSTED` path, verify with `sha512sum`/`sha256sum` or `gpgv` (never `gpg`), and rename only after verification passes.

### 3.4 `qubes-code-quality/SKILL.md` C3.1 (too strict on 30-line cap for upstream backports)
- **Problem:** The 30-line non-test diff cap treats verbatim upstream patch backports and point-release patch refreshes the same as handwritten Qubes code.
- **Evidence:** Single-commit upstream backports routinely add 100-780 lines of `.patch` files (`qubes-xfce4-screensaver` `36da08a`: +228; `qubes-xorg-x11-server` `247837e`: +122; `qubes-xorg-x11-drv-amdgpu` `26a6f23`: +783) while the spec diff itself is 1-9 lines.
- **Proposed addition (append to C3.1):**
  > In upstream-packaging repositories, apply the 30-line threshold to packaging edits (`.spec.in`, `debian/`, `.qubesbuilder`), not to verbatim upstream `git format-patch` backports or patch refreshes across an upstream release.

### 3.5 `qubes-code-quality/SKILL.md` C4.1-C4.3 (too strict on unit-test frameworks and test-first splits)
- **Problem:** C4.1-C4.3 assume every repository has an in-repo test framework (`./run-tests`, `make check`) and ask for baseline-passing tests split into commit 1. None of these 23 repos has a Qubes test suite, and most specs omit or disable `%check`.
- **Evidence:** 0/23 repos have `./run-tests`; 13/18 RPM specs have no `%check`, 3/5 remaining `%check` blocks are conditional/disabled, and 3/9 Debian repos set `nocheck`/`PYBUILD_DISABLE=test`. In `qubes-salt#13` and `#16`, reviewers expect `qubes-builderv2` builds and live runtime verification (for example `qubesctl ... state.single`), not synthetic unit tests.
- **Proposed addition (append to C4.1):**
  > Pure upstream-packaging repositories carry no Qubes test suite. Verify changes by building and installing the package with `qubes-builderv2` (`./qb -c <component> -d <dist> package fetch prep build`) on every target distribution in `.qubesbuilder`, confirming patches apply cleanly (`%autosetup -p1` / `quilt push -a`), keeping existing `%check` or `pybuild` tests green where enabled, and exercising the installed package live on Qubes OS 4.3. Do not invent synthetic unit tests or split commits into "baseline tests + fix" for packaging-only changes.

### 3.6 `qubes-code-quality/SKILL.md` C4.4 (wrong spec/debian paths; missing `rel`/`changelog`, `Epoch:`, and dual-patch sync rules)
- **Problem:** C4.4 names `rpm_spec/*.spec*` and `debian/*.install`, which is wrong for all 23 userland packaging repos. It also omits `rel`/`debian/changelog` ownership, the ban on bumping RPM `Epoch:`, pure-builderv2 repos without `Makefile`, and dual RPM+Debian patch synchronization.
- **Evidence:** 18/18 RPM repos keep `<pkg>.spec.in` or `<pkg>.spec` at repo root (0 use `rpm_spec/`); 8/9 Debian repos use `debian-pkg/debian/`; 0/23 have `archlinux/`. 15/46 commits since 2024-12-14 are dedicated maintainer `version X.Y-R` bumps (`qubes-python-fido2#1` touched neither `rel` nor `changelog`). `qubes-salt#1` explicitly rejected RPM `Epoch:`. `qubes-salt` duplicates all 6 shared patches byte-for-byte in repo root and `debian-pkg/debian/patches/`, and `qubes-python-u2flib-host#7` documents a missed Fedora patch in a dual-target repo.
- **Proposed addition (append to C4.4):**
  > In upstream-packaging repositories, RPM specs live at the repository root (`<pkg>.spec.in` or `<pkg>.spec`, not `rpm_spec/`) and Debian packaging lives under `debian-pkg/debian/`. Do not bump `rel`, edit `debian-pkg/debian/changelog`, or add/bump RPM `Epoch:` in a PR: maintainers create the `version X.Y-R` release commit and tag after merge. Only an upstream version-update PR changes `version` and replaces the tarball checksum file. In dual RPM+Debian repos, keep both trees in sync (`qubes-salt` duplicates shared `.patch` files at repo root and in `debian-pkg/debian/patches/` + `series`; `qubes-linux-gbulb` and `qubes-python-u2flib-host` list them in `series-debian.conf` / `debian-series.conf`). Do not re-add legacy `Makefile` or `Makefile.builder` to pure builderv2 repos (`qubes-xfce4-screensaver`, `qubes-xorg-x11-drv-libinput`, `qubes-xorg-x11-server`).

### 3.7 `qubes-code-quality/SKILL.md` C5.1 (overstates prefix share; omits bare issue-ref norm)
- **Problem:** C5.1 implies `component: summary` prefixes are common and lists `Fixes QubesOS/qubes-issues#N` first. In this family, unprefixed imperative subjects dominate (89% in 2y, 79% all-time), medians are shorter (17-27 chars), and bare `QubesOS/qubes-issues#N` lines or upstream URLs outnumber `Fixes` trailers.
- **Evidence:** 2-year git log across 23 repos: 46 commits, median 17 chars (25 non-version), p90 38.5 (40 non-version), 5/46 (10.9%) prefixed (`ci:`, `rpm:`), 6 bare `QubesOS/qubes-issues#N` lines vs 1 `Fixes`.
- **Proposed addition (append to C5.1):**
  > In upstream-packaging repositories, plain capitalized imperative subjects without a prefix are the default (`Update to 3007.15`, `Backport fix for ...`, `Build for F45 too`); use `rpm:`, `debian:`, or `ci:` only when a commit is specific to one packaging target or CI. Reference issues with `Fixes QubesOS/qubes-issues#N` (when closing) or a bare `QubesOS/qubes-issues#N` / upstream issue URL on its own line.

### 3.8 `qubes-code-quality/references/repos.md` (missing all 23 repos and builderv2 CI summary)
- **Problem:** `references/repos.md` omits all 23 userland packaging repositories, leads its Shared CI section with `.lint`/`.shellcheck` (which 0 of 23 run), and lists `qubes-mgmt-salt` without distinguishing upstream packaging in `qubes-salt`.
- **Evidence:** 20/23 repos run only `r4.x`/`devel` `gitlab-{base,host,vm*}.yml` builderv2 pipelines; 3/23 have legacy `.travis.yml`.
- **Proposed addition to `references/repos.md`:**
  > ### Userland upstream packaging (`qubes-salt`, `qubes-xorg-x11-*`, `qubes-xfce4-screensaver`, `qubes-xfdesktop`, `qubes-libwnck3`, `qubes-openssh`, `qubes-linux-gbulb`, `qubes-linux-scrypt`, `qubes-python-*`)
  > - CI: builderv2 build, install, and reprotest only (`/r4.3/gitlab-{base,host,vm*}.yml`; no `.lint` or `.shellcheck`). Build locally with `./qb -c <component> -d <dist> package fetch prep build`.
  > - Packaging: root `<pkg>.spec.in` (`@VERSION@`, `@REL@`, `@CHANGELOG@`) and/or `debian-pkg/debian/`. Never bump `rel`, `debian/changelog`, or RPM `Epoch:` in a PR. Keep shared patches synced in both root and `debian-pkg/debian/patches/` for `qubes-salt`. See `references/repos/<repo>.md` for per-repo targets, verification methods, and active vs retired status.

### 3.9 `qubes-description-quality/SKILL.md` D1.6 & D2.2 (150-word target is far too long for packaging PRs)
- **Problem:** Section 0 and D2.2 calibrate PR bodies against a 190-word median and set a 150-word target (250 limit). In these 23 packaging repositories, merged human PRs are an order of magnitude shorter: overall median **3 words** (p75 **9 words**, max **91 words** across 104 merged PRs), and external contributors have a median of **27 words** (p75 **27 words**, range 3-91). A 150-250 word essay on a 2-line spec or backport PR reads as filler to maintainers.
- **Evidence:** `data/pr_stats.json` (104 merged human PRs across 23 repos: 89 maintainer PRs median 3 / p75 6 / 38 empty; 15 external contributor PRs median 27 / p75 27 / 0 empty; 0/104 use headings or code blocks).
- **Proposed addition (append to D2.2 under the budget table, keeping the user's 14 Dec folded-traces rule intact):**
  > For upstream-packaging repositories (`qubes-salt`, `qubes-xorg-*`, `qubes-xfce*`, `qubes-libwnck3`, `qubes-openssh`, `qubes-linux-gbulb`, `qubes-linux-scrypt`, `qubes-python-*`), target **40-90 visible words** (limit 120, or 180 for a `sec` item that carries the security-grounds paragraph): 1-2 sentences on what upstream version/patch or packaging bug this fixes and why, 1 sentence naming the `qubes-builderv2` targets and live Qubes OS 4.3 check with the proof link, plus the issue reference, 4.3 note, `Written with AI assistance.`, and full verification traces folded in `<details>` below.
