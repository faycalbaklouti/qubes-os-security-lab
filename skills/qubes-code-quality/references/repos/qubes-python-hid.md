# qubes-python-hid

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | C |
| Test | none: `.qubesbuilder` is `{}`, so builderv2 builds nothing |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | upstream tests in `debian-pkg/debian/rules` |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-hid`-specific facts and exceptions.

## 1. What it is

`qubes-python-hid` is a legacy Debian `stretch` source import of `cython-hidapi` (`0.7.99.6-3`) formerly used by `python-u2flib-host` in Qubes OS R4.0/R4.1. Its `.qubesbuilder` file is empty (`{}`), its `Makefile.builder` restricts builds to `stretch`, and it is inactive on R4.2/R4.3.

## 2. Code style

- **Only repository in this family carrying full upstream C/Cython source in git:** `setup.py` (66 lines, `distutils` + `Cython.Distutils`), `chid.pxd` (36 lines, 2-space indent), `hid.pyx` (155 lines, 2-space top-level / 4-space method bodies, single quotes, raises `IOError`), symlink `hidraw.pyx -> hid.pyx`, and vendored `hidapi/{hidapi/hidapi.h,linux/hid.c,libusb/hid.c,mac/hid.c,windows/hid.c}`.
- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only `/r4.1/` and `/r4.2/` build templates, not `common.yml`.
- **Patch style:** `debian/patches/libhidapi-dev` uses DEP-3 headers (`Description:`, `Author:`, `Bug-Debian:`) to link system `libhidapi-dev` instead of bundled `hidapi/*/hid.c`.
- **Untrusted inputs:** Source is vendored directly in git (no `.qubesbuilder` `source.files` or `Makefile`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` and `/r4.2/` `gitlab-{base,vm}.yml`, but `.qubesbuilder` is `{}` so builderv2 builds nothing.
- **Build-time tests:** None configured (`debian/rules` runs `dh $@ --with python2,python3 --buildsystem=pybuild`).
- **Local verification:** None on R4.3 (retired `stretch`-only repo).

## 4. Packaging

- **Targets:** `Makefile.builder:1-2` enables `DEBIAN_BUILD_DIRS.stretch = debian` only; `.qubesbuilder` is `{}` (intentionally kept empty for R4.2+, reviewed in [#7](https://github.com/QubesOS/qubes-python-hid/pull/7)).
- **Debian layout exception:** Uses top-level **`debian/`** directly (the only Debian repo in this family not using `debian-pkg/debian/`). No `version`/`rel`, no RPM or Arch packaging.
- **Versions and changelogs:** Top entry in `debian/changelog` is `0.7.99.6-3` (Marek, 2017-10-31).

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-04-18).
- **All-time (`--no-merges`):** 12 commits (Marek 7, fepitre 5). Median subject **20 chars**, p90 **31.7 chars**; 16.7% prefixed (`travis:`); 16.7% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 6 merged human PRs (fepitre 5, marmarek 1), 1 closed-unmerged (`#2`), 0 open, 0 excluded.
- **Length and shape:** Median **1.5 visible words**, p75 **5.2 words** (min 0, max 9). 3/6 empty, 0 folds/code blocks.
- **Real examples:**
  - [#7](https://github.com/QubesOS/qubes-python-hid/pull/7) (9 words): "Add builds for R4.2 with Qubes Builder v2".
  - [#6](https://github.com/QubesOS/qubes-python-hid/pull/6) (6 words): "We don't need Travis CI anymore."
- **Closed-unmerged PRs (1):** [#2](https://github.com/QubesOS/qubes-python-hid/pull/2) (`travis: switch to xenial`) was superseded by [#3](https://github.com/QubesOS/qubes-python-hid/pull/3) (`travis: switch to bionic`).

## 7. What reviewers ask for

- On [#7](https://github.com/QubesOS/qubes-python-hid/pull/7), marmarek requested changes verifying empty `.qubesbuilder` (".qubesbuilder is empty here?"); remaining 4 comments (`#5`, `#7`) are `PipelineRetry` triggers. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Submitting changes to this retired `stretch`-only repository (modern Debian ships `python3-hid` directly and Qubes moved to `python-fido2`).
- Editing bundled `hidapi/*/hid.c` when `debian/patches/libhidapi-dev` links system `libhidapi-dev`.

## 9. Sources

- Commit read: `d4a75b0bd3ba` (`main`, 2022-04-18).
- Repository and PRs: https://github.com/QubesOS/qubes-python-hid, [#2](https://github.com/QubesOS/qubes-python-hid/pull/2), [#6](https://github.com/QubesOS/qubes-python-hid/pull/6), [#7](https://github.com/QubesOS/qubes-python-hid/pull/7)
