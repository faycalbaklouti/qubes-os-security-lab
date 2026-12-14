# qubes-python-looseversion

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-looseversion -d vm-bookworm -d vm-trixie package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-looseversion`-specific facts and exceptions.

## 1. What it is

`qubes-python-looseversion` packages PyPI `looseversion` (`1.3.0`, drop-in replacement for `distutils.version.LooseVersion`) for Debian VMs (`vm-bookworm` and `vm-trixie`), primarily as a dependency for `qubes-salt`. It is Debian-only and carries zero downstream patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`debian-pkg/debian/`, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:9-12` pins the tarball with `sha256: looseversion-@VERSION@.tar.gz.sha256` and uses the URL fragment `#/python-looseversion-@VERSION@.tar.gz` so the downloaded filename matches Debian's source package name.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` (`gitlab-base`, `gitlab-dom0`, `gitlab-vm`) and `/r4.2/` (`gitlab-base`, `gitlab-host`, `gitlab-vm`). R4.3 CI lines have not been added yet even though `release4.3` branch and `R4.3.0` tag exist.
- **Build-time tests:** Disabled in `debian-pkg/debian/rules:5-6` (`DEB_BUILD_OPTIONS = nocheck` and `export PYBUILD_DISABLE=test`).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c python-looseversion -d vm-bookworm package fetch prep build
  ./qb -c python-looseversion -d vm-trixie package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `vm-bookworm` and `vm-trixie` Debian builds (`debian-pkg/debian`). No RPM spec or Arch packaging.
- **Debian (`debian-pkg/debian/`, symlink `debian -> debian-pkg/debian`):** `debhelper-compat (= 13)`, `pybuild-plugin-pyproject`, `python3-hatchling`.
- **Versions and changelogs:** Uses `version` (`1.3.0`) with **no `rel` file**; the Debian revision (`1.3.0-1`) lives solely in `debian-pkg/debian/changelog`, maintained by Marek (`a691374`). PRs should not edit `debian-pkg/debian/changelog`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 3 commits (Jun 2023 - Jan 2024), 100% Marek Marczykowski-Górecki (`Package looseversion for Debian`, `Enable trixie build`, `Update to 1.3.0`). Median subject **19 chars**, p90 **28.6 chars**; 0 prefixes; 1/3 has a body.

## 6. PR descriptions

- **Dataset (the PR export):** 0 PRs on GitHub (all 3 commits were pushed directly to `main`). Follow the concise packaging PR norms in [the family guide](../families/packaging-userland.md).

## 7. What reviewers ask for

- No PR review threads exist in the PR export. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Dropping the `#/python-looseversion-@VERSION@.tar.gz` filename hint from `.qubesbuilder:11` without checking `source_deb` orig-tarball naming.
- Adding a `rel` file or editing `debian-pkg/debian/changelog` in a contributor PR.

## 9. Sources

- Commit read: `a6913740758b` (`main`, 2024-01-23).
- Repository: https://github.com/QubesOS/qubes-python-looseversion
