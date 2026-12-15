# qubes-sbsigntools

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Shell |
| Test | `./qb -c sbsigntools -d host-fc37 package fetch prep build` (its `%check` runs `make check`) |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | `make check` in `%check` |

## 1. What it is

RPM packaging repository for `sbsigntools` (UEFI Secure Boot PE/COFF signing tools: `sbsign`, `sbverify`, `sbattach`, `sbkeysync`, `sbsiglist`, `sbvarsign`) in Qubes OS dom0 (R4.1 and R4.2). It carries Fedora/openSUSE-derived `sbsigntools.spec.in`, a committed tarball with bundled `ccan` built by `sbsigntools-mktarball.sh`, and 3 active patches including `--hash-only` for safeboot. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Spec (`sbsigntools.spec.in`):** 88-line spec using `%autosetup -p1` (`line 56`), `_warning_options -Wall -Werror=format-security -Wno-deprecated-declarations` (`line 2`), and explicit `Provides: bundled(ccan-*)` declarations (`lines 34-50`). Active patches (`Patch0`–`Patch2`, `lines 15-20`) disable git/ccan fetching during `autogen.sh`, link Fedora `gnu-efi`, and add `--hash-only`.
- **Tarball helper (`sbsigntools-mktarball.sh`):** `#!/bin/bash` with `set -e` (`line 3`), pinned upstream `version` and `commit` (`lines 15-16`), and explicit `ccan_modules` list (`line 22`).
- **Source handling:** Unlike download-and-verify repos, `sbsigntools-0.9.5.tar.xz` is committed directly to git (`create-archive: false` in `.qubesbuilder:6`) because upstream tarballs omit bundled `ccan` (`sbsigntools.spec.in:10-12`).

## 3. Tests and CI

One of only two repositories in this family with an active RPM `%check` test suite: `sbsigntools.spec.in:66-69` runs `make check` under `%bcond_without check` (`line 1`, using `BuildRequires: openssl` at `line 31`). No linter runs in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build (including `%check` / `make check`) via `qubes-builderv2`:
  ```sh
  ./qb -c sbsigntools -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-6` targets `host/rpm` (`sbsigntools.spec`) with `create-archive: false`. `ExclusiveArch: x86_64 aarch64 %{arm} %{ix86}` (`spec.in:22`).
- `version` (`0.9.5`) and `rel` (`2`) expand `@VERSION@` and `@REL@%{?dist}` (`spec.in:5-6`); `%changelog` uses `@CHANGELOG@` (`spec.in:88`). Maintainers (`marmarek`, 4/4 recent bumps) handle version updates.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`7` human commits, last commit 2024-04-22; 6 `Marek Marczykowski-Górecki`, 1 `Ivan Kardykov`):
- **Subject length:** median 30 chars (36 non-bump), p90 36, max 39, 0 over 60.
- **Prefixes:** 0/7 prefixed; imperative subjects (`Update to 0.9.5`, `add --hash-only option used by safeboot`).
- **Bodies & trailers:** 1/7 (14.3%) has a 1-line body; 0 trailers. Median 2 files changed.

## 6. PR descriptions

From all 3 PRs (2 merged human, 1 closed-unmerged human; 0 excluded):
- **Length:** Median 6.5 visible words, p75 8, max 8; 0 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#3](https://github.com/QubesOS/qubes-sbsigntools/pull/3) (`marmarek`, 8w): "Partially based on a PR done by @ZYousef"
  - [#1](https://github.com/QubesOS/qubes-sbsigntools/pull/1) (`jevank`, 5w): links the upstream `osresearch/safeboot` discussion.
- **Closed-unmerged patterns:** [#2](https://github.com/QubesOS/qubes-sbsigntools/pull/2) replaced pinned commit hashing in `sbsigntools-mktarball.sh` and was reworked in [#3](https://github.com/QubesOS/qubes-sbsigntools/pull/3).

## 7. What reviewers ask for

- **Keep commit-hash pinning for upstream integrity:** "using the commit is intentional because it ensures integrity" ([#2](https://github.com/QubesOS/qubes-sbsigntools/pull/2)).

## 8. Avoid

- Disabling `%bcond_without check` / `make check` (`sbsigntools.spec.in:1,66-69`).
- Replacing the committed `sbsigntools-*.tar.xz` with an upstream tarball missing bundled `ccan` (`sbsigntools-mktarball.sh` generates it).
- Removing `sbsign-add-hash-only-option.patch` (`Patch2`, needed for safeboot) or leaving stale unused patches in git.

## 9. Sources

- Commit read: `44dcde72db4b` (`main`, 2024-04-22)
- PR dataset:  (3 PRs; 2 merged human, 1 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-sbsigntools
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
