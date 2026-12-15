# qubes-python-fido2

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-fido2 -d vm-bookworm -d vm-trixie package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-fido2`-specific facts and exceptions.

## 1. What it is

`qubes-python-fido2` packages Yubico's `python-fido2` library (`1.2.0`) for Debian VMs (`vm-bookworm` and `vm-trixie`) in Qubes OS, replacing the obsolete `qubes-python-u2flib-host`. It is Debian-only because Fedora ships a current `python3-fido2` package directly.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only builderv2 templates, not `common.yml`.
- **Scripts:** `debian-pkg/debian/upstream/signing-key.sh` (`#!/usr/bin/env bash`, `set -euo pipefail`, tab-indented blocks) regenerates the armored minimal keyring `signing-key.asc` and passes `shellcheck -e SC1117` with zero warnings.
- **Untrusted inputs:** The **only active R4.3 repository** in this family using OpenPGP detached signature verification in `.qubesbuilder:9-13` (`signature: .../fido2-@VERSION@.tar.gz.sig` verified against `pubkeys: [debian-pkg/debian/upstream/signing-key.asc]`). Legacy `Makefile:22-26` also verifies with `gpgv --keyring` before renaming `$@.UNTRUSTED`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-{base,host,vm}.yml` (builderv2 skips host/RPM jobs where `.qubesbuilder` defines none; builds and installs `vm-bookworm` and `vm-trixie` `.deb` packages).
- **Build-time tests:** `debian-pkg/debian/rules:5-6` runs `dh $@ --with python3 --buildsystem=pybuild` without `nocheck`, so upstream unit tests run during package build.
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c python-fido2 -d vm-bookworm package fetch prep build
  ./qb -c python-fido2 -d vm-trixie package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `vm-bookworm` and `vm-trixie` Debian packages (`debian-pkg/debian`). Ubuntu `jammy` was dropped in `aaffb1b` due to old `python3-cryptography`. No RPM spec or Arch packaging.
- **Debian (`debian-pkg/debian/`, symlink `debian -> debian-pkg/debian`):** `debhelper-compat (= 13)`, `pybuild-plugin-pyproject`, `python3-poetry`, `Rules-Requires-Root: no`, source format `3.0 (quilt)`. Overrides `dh_installchangelogs` to install `NEWS` (`rules:8-9`).
- **Signing key updates:** Update fingerprints in `signing-key.sh` and regenerate `signing-key.asc` via minimal export (`--export-options export-minimal`), as in [#1](https://github.com/QubesOS/qubes-python-fido2/pull/1).
- **Versions and changelogs:** Maintainer-only `version X.Y.Z-R` commits (`46f18d6`, `66d505e`) bump `rel` and `debian-pkg/debian/changelog`. Contributor PR [#1](https://github.com/QubesOS/qubes-python-fido2/pull/1) touched neither.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 4 commits, 100% Marek Marczykowski-Górecki (`version 1.1.2-3`, `ci: remove R4.1, add R4.3`, `Drop Ubuntu jammy support`, `version 1.2.0-1`). Median subject **20 chars**, p90 **25 chars**; 1/4 prefixed (`ci:`); 1/4 body.
- **All-time (`--no-merges`):** 8 commits (Marek 7, PeakUnshift 1). Median **17 chars**, p90 **25 chars**; 12.5% prefixed; 37.5% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 2 merged human PRs (peakunshift 1, marmarek 1), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **9.0 visible words**, p75 **13.5 words** (0 and 18 words); 0 `<details>` folds or code blocks.
- **Real examples:**
  - [#1](https://github.com/QubesOS/qubes-python-fido2/pull/1) (18 words, external contributor): "Update the list of keys for Yubico developers who are currently releasing code" plus `Fixes` issue URL.
  - [#2](https://github.com/QubesOS/qubes-python-fido2/pull/2) (0 words, marmarek): title `Update to 1.2.0` alone.

## 7. What reviewers ask for

- Only 1 `PipelineRetry` comment exists (on `#2`); [#1](https://github.com/QubesOS/qubes-python-fido2/pull/1) merged without changes after regenerating `signing-key.asc` from `signing-key.sh` without touching `rel` or `changelog`. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Replacing GPG `.sig` verification in `.qubesbuilder` with a bare hash file when Yubico publishes `.sig` signatures.
- Editing `signing-key.asc` by hand without keeping `signing-key.sh` in sync.
- Bumping `rel` or editing `debian-pkg/debian/changelog` in a PR.

## 9. Sources

- Commit read: `66d505ea7288` (`main`, 2025-01-11).
- Repository and PRs: https://github.com/QubesOS/qubes-python-fido2, [#1](https://github.com/QubesOS/qubes-python-fido2/pull/1), [#2](https://github.com/QubesOS/qubes-python-fido2/pull/2)
