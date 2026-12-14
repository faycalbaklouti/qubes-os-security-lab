# qubes-python-panflute

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-panflute -d host-fc41 -d vm-fc44 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-panflute`-specific facts and exceptions.

## 1. What it is

`qubes-python-panflute` packages PyPI `panflute` (`1.12.5-2`, Pythonic Pandoc filters) as an RPM for Qubes OS dom0 and Fedora VMs. It has been untouched since May 2022 (tagged in `R4.2.0` and `R4.3.0`) and carries zero downstream patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`python-panflute.spec`, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:9-12` pins the tarball with `sha256: panflute-1.12.5.tar.gz.sha256` (hardcoded version, not `@VERSION@`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` (`gitlab-base`, `gitlab-dom0`, `gitlab-vm`) and `/r4.2/` (`gitlab-base`, `gitlab-host`, `gitlab-vm`).
- **Build-time tests:** None (`python-panflute.spec` has no `%check`; test-only `Requires` were commented out in `02de9fe`, lines 35-38).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c python-panflute -d host-fc41 package fetch prep build
  ./qb -c python-panflute -d vm-fc44 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM builds (`python-panflute.spec`). No Debian or Arch packaging.
- **Static `.spec` quirk:** `python-panflute.spec` (66 lines, `pyp2rpm-3.3.4`) is **not** a `.spec.in` template and there are **no `version` or `rel` files**. Version `1.12.5` is hardcoded in `python-panflute.spec:5`, `Makefile:1`, and `.qubesbuilder:10-11`, and `%changelog` is static (lines 64-66). Uses legacy `%py3_build`/`%py3_install`.
- **Versions and changelogs:** Maintainers manage `Version`/`Release` and `%changelog`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-05-09).
- **All-time (`--no-merges`):** 10 commits (Marek 5, fepitre 4, Demi Marie Obenour 1). Median subject **24 chars**, p90 **42.7 chars**; 20% prefixed (`rpm:`, `.qubesbuilder:`); 30% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 3 merged human PRs (fepitre 2, DemiMarie 1), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **9.0 visible words**, p75 **18.0 words** (6, 9, and 27 words); 0 folds/code blocks.
- **Real examples:**
  - [#1](https://github.com/QubesOS/qubes-python-panflute/pull/1) (27 words): "curl has a better security track record than wget".
  - [#3](https://github.com/QubesOS/qubes-python-panflute/pull/3) (9 words): "Add builds for R4.2 with Qubes Builder v2".

## 7. What reviewers ask for

- Both comments on [#3](https://github.com/QubesOS/qubes-python-panflute/pull/3) are `PipelineRetry` triggers (0 substantive review threads). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Updating `Version:` in `python-panflute.spec` without also updating `.qubesbuilder` and `Makefile` (unless converting the repo to `.spec.in` + `version` + `rel`).
- Uncommenting test-only runtime `Requires` (`python-panflute.spec:35-38`).

## 9. Sources

- Commit read: `727de1e6ccd5` (`main`, 2022-05-09).
- Repository and PRs: https://github.com/QubesOS/qubes-python-panflute, [#1](https://github.com/QubesOS/qubes-python-panflute/pull/1), [#3](https://github.com/QubesOS/qubes-python-panflute/pull/3)
