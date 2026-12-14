# qubes-python-qasync

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-qasync -d host-fc41 -d vm-trixie package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-qasync`-specific facts and exceptions.

## 1. What it is

`qubes-python-qasync` packages PyPI `qasync` (`0.27.1`, PEP 3156 `asyncio` event loop for PyQt/PySide, successor to `quamash`) for Qubes OS dom0 (RPM) and VMs (RPM and Debian). It carries zero downstream source patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`python-qasync.spec.in`, `debian-pkg/debian/`, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:19-21` verifies the PyPI tarball with `sha256: qasync-@VERSION@.tar.gz.sha256`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, and `/r4.3/gitlab-vm.yml` (R4.3 only).
- **Build-time tests:** RPM (`python-qasync.spec.in`) has no `%check`. Debian (`debian-pkg/debian/rules:8-11`) comments out `PYBUILD_DISABLE=test`, so `dh --with python3 --buildsystem=pybuild` runs upstream tests if present.
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c python-qasync -d host-fc41 package fetch prep build
  ./qb -c python-qasync -d vm-trixie package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM (`python-qasync.spec`) plus `vm` Debian (`debian-pkg/debian`), with `vm-jammy` explicitly disabled (`build: []`, commit `9db6f53`). No `archlinux/`.
- **RPM (`python-qasync.spec.in`, 52 lines):** PEP 517 build using `%pyproject_wheel`, `%pyproject_install`, `%pyproject_save_files qasync`, `BuildRequires: python3-poetry-core >= 1.5.0`, `Version: @VERSION@`, `Release: @REL@%{?dist}`, and `@CHANGELOG@` (`5072672`).
- **Debian (`debian-pkg/debian/`, symlink `debian -> debian-pkg/debian`):** `debhelper (>= 13)`, `pybuild-plugin-pyproject`, `python3-poetry-core`, `python3-pyqt5` (`6469835`).
- **Versions and changelogs:** Maintainer-only `version X.Y.Z-R` commits (`e45b762`, `0bf11d3`) bump `rel` and `debian-pkg/debian/changelog`. PRs must not touch either.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2024-10-29).
- **All-time (`--no-merges`):** 19 commits (Marek 12, fepitre 5, Demi Marie Obenour 2). Median subject **27 chars**, p90 **40 chars**; 26.3% prefixed (`rpm:`, `deb:`, `CI:`, `.qubesbuilder:`); 26.3% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 7 merged human PRs (fepitre 3, marmarek 2, DemiMarie 2), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **6.0 visible words**, p75 **12.0 words** (min 0, max 27). 2/7 empty (both marmarek version updates), 1/7 issue link only, 2/7 short 1-2 sentence technical rationales, 0 folds/code blocks.
- **Real examples:**
  - [#2](https://github.com/QubesOS/qubes-python-qasync/pull/2) (15 words): "The former is faster and handles errors (such as permission denied reading the file) correctly."
  - [#1](https://github.com/QubesOS/qubes-python-qasync/pull/1) (27 words): "curl has a better security track record than wget".
  - [#3](https://github.com/QubesOS/qubes-python-qasync/pull/3) (1 word): bare `qubes-issues#7134` URL.

## 7. What reviewers ask for

- All 4 comments (`#6`, `#7`) are `PipelineRetry` triggers (0 substantive review threads). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Reverting `python-qasync.spec.in` or `debian-pkg/debian/control` to legacy `setup.py` / `%py3_build` (upstream uses `poetry-core`).
- Re-enabling `vm-jammy` without confirming Poetry/PyQt compatibility, or bumping `rel`/`debian/changelog` in a PR.

## 9. Sources

- Commit read: `e45b762f3e1a` (`main`, 2024-10-29).
- Repository and PRs: https://github.com/QubesOS/qubes-python-qasync, [#1](https://github.com/QubesOS/qubes-python-qasync/pull/1), [#2](https://github.com/QubesOS/qubes-python-qasync/pull/2), [#3](https://github.com/QubesOS/qubes-python-qasync/pull/3)
