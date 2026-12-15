# qubes-python-u2flib-host

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-u2flib-host -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-u2flib-host`-specific facts and exceptions.

## 1. What it is

`qubes-python-u2flib-host` packages Yubico's legacy `python-u2flib-host` library (`3.0.3`, U2F token communication) for Qubes OS R4.1/R4.2 RPM and older Debian (`buster`, `bullseye`) targets. Upstream deprecated it in favor of `python-fido2` (see `qubes-python-fido2`), and this repo has had no commits since October 2022.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`.spec.in`, `debian-pkg/debian/`, 10 root patches, 1 Debian patch, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Patches:** Root patches `0001-*.patch` through `0010-*.patch` (8 upstream commits + 2 Qubes device-ID additions for Nitrokey and SoloKeys) use `git format-patch` headers. `debian-pkg/debian/patches/0001-create-test-init.patch` adds an empty `test/__init__.py` for Debian tests.
- **Untrusted inputs:** `.qubesbuilder:25-27` pins the PyPI tarball with `sha256: python-u2flib-host-3.0.3.tar.gz.sha256` (hardcoded version).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` (`gitlab-base`, `gitlab-dom0`, `gitlab-vm`) and `/r4.2/` (`gitlab-base`, `gitlab-host`, `gitlab-vm`) only. Not enabled for R4.3.
- **Build-time tests:** RPM (`python3-u2flib-host.spec.in:60-61`) comments out `%check`. Debian (`debian-pkg/debian/rules:8-11`) runs `pybuild` tests during build using `0001-create-test-init.patch`.
- **Local build command (from `qubes-builderv2`, R4.2 config):**
  ```sh
  ./qb -c python-u2flib-host -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM (`python3-u2flib-host.spec`), plus `vm-buster` and `vm-bullseye` Debian (`debian-pkg/debian`) running `@PLUGINS_DIR@/source_deb/scripts/debian-quilt @SOURCE_DIR@/debian-series.conf @BUILD_DIR@/debian/patches`. No `archlinux/`.
- **RPM (`python3-u2flib-host.spec.in`, 71 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, `Patch01`-`Patch10`, `%autosetup -n %{pypi_name}-%{version} -p1`, legacy `%py3_build`/`%py3_install`, and a **static `%changelog`** (lines 69-71; no `@CHANGELOG@`).
- **Dual-patch sync (proven failure mode):** New patches must be wired into both `python3-u2flib-host.spec.in` and `debian-series.conf`; in [#5](https://github.com/QubesOS/qubes-python-u2flib-host/pull/5) a contributor missed Fedora and had to send follow-up [#7](https://github.com/QubesOS/qubes-python-u2flib-host/pull/7).
- **Versions and changelogs:** Maintainer-only `version 3.0.3-R` commits (`6e33113`, `295d1fd`) bump `rel` and `debian-pkg/debian/changelog`. PRs must not touch either.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-10-12).
- **All-time (`--no-merges`):** 39 commits (Marek 24, fepitre 10, Demi Marie Obenour 3, others 2). Median subject **24 chars**, p90 **42 chars**; 25.6% prefixed; 35.9% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 13 merged human PRs (fepitre 9, DemiMarie 2, o- 2), 1 closed-unmerged (`#12`), 0 open, 0 excluded.
- **Length and shape:** Median **3.0 visible words**, p75 **15.0 words** (min 0, max 34). 4/13 empty, 3/13 link an issue/PR, 0 folds/code blocks.
- **Real examples:**
  - [#5](https://github.com/QubesOS/qubes-python-u2flib-host/pull/5) (34 words, external contributor): "Allow the USBID of all devices using the firmware from solokeys" plus upstream source link.
  - [#7](https://github.com/QubesOS/qubes-python-u2flib-host/pull/7) (25 words): "my original patch was not included in fedora builds."
  - [#11](https://github.com/QubesOS/qubes-python-u2flib-host/pull/11) (15 words): "The former is faster and handles errors" (`$(file <)` over `$(shell cat)`).
- **Closed-unmerged PRs (1):** [#12](https://github.com/QubesOS/qubes-python-u2flib-host/pull/12) (`Add Debian bookworm support`) was superseded by direct commit `1abfe18`.

## 7. What reviewers ask for

- All 11 comments (`#10`, `#14`) are `PipelineRetry` triggers (0 substantive code-review threads). Ensure any patch is wired into both RPM and Debian (`#5`/`#7`), and see [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Sending R4.3 feature or device-ID PRs here (`qubes-python-fido2` replaced U2F host packaging).
- Adding a patch to `debian-series.conf` without adding it to `python3-u2flib-host.spec.in` (or vice versa), or bumping `rel`/`debian/changelog`.

## 9. Sources

- Commit read: `6e33113db7f0` (`main`, 2022-10-12).
- Repository and PRs: https://github.com/QubesOS/qubes-python-u2flib-host, [#5](https://github.com/QubesOS/qubes-python-u2flib-host/pull/5), [#7](https://github.com/QubesOS/qubes-python-u2flib-host/pull/7), [#11](https://github.com/QubesOS/qubes-python-u2flib-host/pull/11), [#12](https://github.com/QubesOS/qubes-python-u2flib-host/pull/12)
