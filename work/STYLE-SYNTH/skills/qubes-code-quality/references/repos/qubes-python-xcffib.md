# qubes-python-xcffib

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-xcffib -d vm-buster package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-xcffib`-specific facts and exceptions.

## 1. What it is

`qubes-python-xcffib` packages PyPI `xcffib` (`0.8.1`, XCB Python bindings built on `cffi`) for older Debian (`vm-buster`) VMs in Qubes OS R4.1/R4.2. It is effectively retired for R4.3 (last commit October 2022, tagged through `R4.1.0`) and carries zero downstream patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`debian-pkg/debian/`, unused `python-xcffib.spec.in`, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:7-9` pins the PyPI tarball with `sha256: xcffib-0.8.1.tar.gz.sha256` (hardcoded version, not `@VERSION@`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` (`gitlab-base`, `gitlab-dom0`, `gitlab-vm`) and `/r4.2/` (`gitlab-base`, `gitlab-host`, `gitlab-vm`) only. Not enabled for R4.3.
- **Build-time tests:** Disabled in `debian-pkg/debian/rules:5-6` via both `DEB_BUILD_OPTIONS = nocheck` and `export PYBUILD_DISABLE=test` (added in [#4](https://github.com/QubesOS/qubes-python-xcffib/pull/4) because `pybuild` ignored `nocheck` alone). `python-xcffib.spec.in` has no `%check`.
- **Local build command (from `qubes-builderv2`, legacy R4.1/R4.2 config):**
  ```sh
  ./qb -c python-xcffib -d vm-buster package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `vm-buster` Debian package (`debian-pkg/debian`) only. Although `python-xcffib.spec.in` (63 lines, `@VERSION@`/`@REL@`/`@CHANGELOG@`, legacy `%py3_build`) sits at repo root, neither `.qubesbuilder` nor `Makefile.builder` enables RPM builds.
- **Debian (`debian-pkg/debian/`, symlink `debian -> debian-pkg/debian`):** `debhelper (>= 9)`, `pybuild`, source format `3.0 (quilt)`.
- **Versions and changelogs:** Maintainer-only `version 0.8.1-R` commits (`09c10f0`, `b81409a`) bump `rel` and `debian-pkg/debian/changelog`. PRs must not touch either.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-10-29).
- **All-time (`--no-merges`):** 34 commits (fepitre 17, Marek 12, Demi Marie Obenour 3, unman 2). Median subject **28 chars**, p90 **51.4 chars**; 38.2% prefixed (`travis:`, `debian:`, `centos:`, `rpm:`, `Makefile.builder:`); 35.3% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 14 merged human PRs (fepitre 10, unman 2, DemiMarie 2), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **1.5 visible words**, p75 **8.2 words** (min 0, max 27). 7/14 empty, 3/14 reference `qubes-issues`, 0 folds/code blocks.
- **Real examples:**
  - [#4](https://github.com/QubesOS/qubes-python-xcffib/pull/4) (25 words, unman): "to disable tests in Python build we need to use `PYBUILD_DISABLE`."
  - [#12](https://github.com/QubesOS/qubes-python-xcffib/pull/12) (15 words, DemiMarie): "The former is faster and handles errors" (`$(file <)` over `$(shell cat)`).
  - [#3](https://github.com/QubesOS/qubes-python-xcffib/pull/3) (4 words, unman): "Closes QubesOS/qubes-issues#4330".

## 7. What reviewers ask for

- All 6 comments (`#9`, `#14`) are `PipelineRetry` triggers (0 substantive code-review threads). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Treating `python-xcffib.spec.in` as an active RPM target (disabled in `.qubesbuilder` and `Makefile.builder`).
- Submitting R4.3 PRs to this retired `vm-buster`-only repository without maintainer request.

## 9. Sources

- Commit read: `09c10f07c1e0` (`main`, 2022-10-29).
- Repository and PRs: https://github.com/QubesOS/qubes-python-xcffib, [#3](https://github.com/QubesOS/qubes-python-xcffib/pull/3), [#4](https://github.com/QubesOS/qubes-python-xcffib/pull/4), [#12](https://github.com/QubesOS/qubes-python-xcffib/pull/12)
