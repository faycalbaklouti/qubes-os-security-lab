# qubes-python-objgraph

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c python-objgraph -d host-fc41 -d vm-fc44 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-objgraph`-specific facts and exceptions.

## 1. What it is

`qubes-python-objgraph` packages PyPI `objgraph` (`3.6.2`, Python object reference graph drawing via Graphviz) as an RPM for Qubes OS dom0 and Fedora VMs. It is a thin `pyp2rpm`-derived spec repository with zero downstream patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`python-objgraph.spec.in`, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:11-13` verifies the PyPI tarball with `sha256: objgraph-@VERSION@.tar.gz.sha256`; legacy `Makefile:13` checks `sha256sum --status --strict -c` on `$@.UNTRUSTED`. When bumping upstream versions, cross-confirming the tarball hash against an independent distribution source (for example Debian's `.dsc`, as in [#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5)) is good practice.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-{base,host,vm}.yml` (build, install, and `reprotest`).
- **Build-time tests:** `python-objgraph.spec.in:52-57` runs `%{__python3} setup.py test` only under `%if 0%{?fedora} < 41`; tests are disabled on Fedora 41+ due to upstream `mgedmin/objgraph#80` (commit `1678d52`).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c python-objgraph -d host-fc41 package fetch prep build
  ./qb -c python-objgraph -d vm-fc44 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM builds (`python-objgraph.spec`). No Debian or Arch packaging.
- **RPM (`python-objgraph.spec.in`, 71 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, `BuildArch: noarch`, `%autosetup -p1 -n %{pypi_name}-%{version}`, legacy `%py3_build`/`%py3_install`, builds Sphinx HTML docs into `python-objgraph-doc` (lines 45-47, 66-68), and ends with `%changelog` `@CHANGELOG@`. Commit `255d0b3` dropped `BuildRequires: python3-mock`.
- **Versions and changelogs:** Maintainers bump `version`/`rel` in dedicated `version X.Y.Z` commits (`9fdb1e0`, `1cb5d92`). PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 2 commits on 2026-07-28, 100% Marek Marczykowski-Górecki (`Drop BR: python3-mock` with 1-line rationale body, and `version 3.6.2`). Median subject **17 chars**, p90 **20.2 chars**; 0 prefixes; 1/2 body.
- **All-time (`--no-merges`):** 33 commits (Marek 19, fepitre 12, Demi Marie Obenour 2). Median **18 chars**, p90 **32.8 chars**; 21.2% prefixed; 33.3% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 8 merged human PRs (fepitre 7, marmarek 1), 1 closed-unmerged (`#5`), 0 open, 0 excluded.
- **Length and shape:** Median **0.5 visible words**, p75 **3.8 words** (min 0, max 9). 4/8 empty, 2/8 link a `qubes-issues` ticket, 0 folds/code blocks.
- **Real examples:**
  - [#8](https://github.com/QubesOS/qubes-python-objgraph/pull/8) (1 word): bare `qubes-issues#6982` URL.
  - [#7](https://github.com/QubesOS/qubes-python-objgraph/pull/7) (9 words): "Add builds for R4.2 with Qubes Builder v2".
  - [#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5) (closed, 9 words): "Source hash cross confirmed with" Debian `.dsc` URL.
- **Closed-unmerged PRs (1):** [#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5) (`Update to 3.5.0 and handle python3.10`) was closed after marmarek cherry-picked parts onto `main` ("I've picked parts of it into my commits.").

## 7. What reviewers ask for

- Most comments (7 of 11) are `PipelineRetry`/`PipelineRefresh` triggers; substantive comments cover GitLab CI app enablement ([#4](https://github.com/QubesOS/qubes-python-objgraph/pull/4)) and partial cherry-picking during version updates ([#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5)). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Re-enabling `%check` on Fedora 41+ without verifying upstream `mgedmin/objgraph#80` (and setuptools `setup.py test` removal).
- Bumping `rel` in a PR.

## 9. Sources

- Commit read: `9fdb1e06a6d4` (`main`, 2026-07-28).
- Repository and PRs: https://github.com/QubesOS/qubes-python-objgraph, [#4](https://github.com/QubesOS/qubes-python-objgraph/pull/4), [#5](https://github.com/QubesOS/qubes-python-objgraph/pull/5), [#7](https://github.com/QubesOS/qubes-python-objgraph/pull/7), [#8](https://github.com/QubesOS/qubes-python-objgraph/pull/8)
