# qubes-zfs-dkms

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c zfs-dkms -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's existing source checksums |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

`qubes-zfs-dkms` is a packaging-only repository (8 tracked files) that builds the `zfs-dkms` `noarch` RPM for Qubes OS dom0 from official upstream OpenZFS release tarballs (`.qubesbuilder:1-11`, `zfs-dkms.spec.in:13-24`). It holds no ZFS C source code: `qubes-builderv2` downloads `zfs-@VERSION@.tar.gz` and its `.asc` OpenPGP signature from `openzfs/zfs` releases and verifies them against the checked-in `zfs-key.asc` (`b303ef7`). OpenZFS code bugs belong upstream in `openzfs/zfs`.

## 2. Code style

- **Files and layout:** 8 files total: `.gitlab-ci.yml`, `.qubesbuilder`, `README.md`, `version`, `rel`, `zfs-dkms.spec.in` (177 lines), `zfs-key.asc`, `.gitignore`.
- **RPM spec style (`zfs-dkms.spec.in`):** Derived from upstream OpenZFS's `zfs-dkms.spec`, using 4-space indentation inside `%prep`/`%install`/`%pre`/`%post`/`%preun` POSIX shell scriptlets, `Name: %{module}-dkms`, `Version: @VERSION@`, `Release: @REL@%{dist}`, `BuildArch: noarch`, `AutoReqProv: no`, and `License: CDDL`.
- **Kernel version ceiling (`zfs-dkms.spec.in:33-36`):** Qubes kernels carry RPM `Epoch: 1000` (`f8c56a9`), so all four lines (`Requires: kernel-devel <= 1000:X.Y.1000`, `Requires(post):`, `Conflicts: kernel-devel > 1000:X.Y.1000`, `Conflicts: kernel-latest-devel > 1000:X.Y.1000`) must keep the `1000:` epoch prefix and stay in sync when updating the supported kernel ceiling (`7a060d4`, `716a1f6`, `03feba5`).
- **Upstream metadata snippets:** Any borrowed snippet (such as the ArchZFS `META` `Linux-Maximum` adjustment at `zfs-dkms.spec.in:54-67`) uses explicit `SPDX-SnippetBegin`/`SPDX-SnippetEnd` license attribution and verifies its `sed` change with `grep -qx`.
- **Source verification:** Never replace OpenPGP verification (`signature:` + `pubkeys: [zfs-key.asc]` in `.qubesbuilder:8-11`) with unverified URLs or bare checksums (`b303ef7`).

## 3. Tests and CI

- **CI (`.gitlab-ci.yml:1-5`):** Includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml` from `QubesOS/qubes-continuous-integration` (dom0 RPM build, install, repro; no lint or unit test jobs).
- **Tests:** None in the repository.
- **Local checks before submitting:**
  - Verify `rpmlint zfs-dkms.spec.in` / `qubes-builderv2` build against the target Qubes 4.3 `host-fc41` chroot.
  - Check that `version` matches an upstream OpenZFS release tag signed by `zfs-key.asc` and that the `kernel-devel <= 1000:...` ceiling matches upstream OpenZFS `META` `Linux-Maximum`.
  - Test installing/upgrading/removing the built `zfs-dkms` RPM in a scratch dom0 with DKMS (`dkms status`).

## 4. Packaging

- Host-only `noarch` RPM (`.qubesbuilder:1-4`, `zfs-dkms.spec.in`). Uses `version` (`2.4.5`) and `rel` (`1`). Note `zfs-dkms.spec.in` currently has **no `%changelog` section** (unlike other Qubes specs).
- Unlike most Qubes repos, contributors have opened upstream OpenZFS version-bump PRs modifying `version` and `zfs-dkms.spec.in` (`1a4e14a`, `3578cf4`), while Marek Marczykowski-Górecki still commits `rel` resets/bumps (`db2d068`, `524e251`, `ecbd471`) and release bumps (`5df69e7`). When only fixing the spec without upgrading upstream OpenZFS, do not bump `rel`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `main` (`n = 21`, the repo's entire history; 0 bot commits; Marek Marczykowski-Górecki 13, Kamil Aronowski 5, strategictraveler 3):

- **Subject length:** median 15 chars, p90 40.0, range 15-61 (95.2% <= 60 chars, 90.5% <= 50 chars).
- **Prefix and case:** Only 1/21 (4.8%) prefixed (`ci:`); 61.9% start lowercase because 12/21 commits are `version X.Y.Z-R` bumps; non-version commits are capitalized imperatives (`Update supported kernel version`, `Adjust required kernel-devel version`). 0% trailing period.
- **Body and trailers:** Only 19.0% (4/21) have bodies (median 1.5 lines). Zero `Signed-off-by:` or `QubesOS/qubes-issues#` trailers; 0 fixups/reverts; median 1 file per commit (p90 2.0).

## 6. PR descriptions

From the PR export (6 PRs total; 5 merged human PRs, 1 closed-unmerged, 0 excluded):

- **Length and structure:** Ultra-terse: **median 0 visible words, p75 5.0, range 0-17** (3 of 5 merged PRs have empty bodies). Zero headings, bullets, code blocks, or `<details>` folds. Non-empty bodies are a single sentence or cross-repo link.
- **Real merged examples:**
  - https://github.com/QubesOS/qubes-zfs-dkms/pull/5 (17 words): `"OpenZFS since 2.4.2 supports up to Linux 7.1"` plus an upstream OpenZFS issue comment link.
  - https://github.com/QubesOS/qubes-zfs-dkms/pull/4 (5 words): `"For QubesOS/qubes-linux-kernel/pull/1275"`.
  - https://github.com/QubesOS/qubes-zfs-dkms/pull/2 (0 words): title and commit diff carry the full explanation.
- **Closed-unmerged PRs (1):** https://github.com/QubesOS/qubes-zfs-dkms/pull/3 was superseded by a direct maintainer version bump (`"I missed this one, already done"`).
- **For our PRs:** Keep visible prose to 1-2 short sentences linking the upstream OpenZFS release/issue and test result, with verification trace folded and `Written with AI assistance.` last.

## 7. What reviewers ask for

Reviews are handled by `marmarek` (`MEMBER`) and are brief:

- **Clean commit history (no WIP commits):** On https://github.com/QubesOS/qubes-zfs-dkms/pull/1, `marmarek` asked: `"Please cleanup the commit history (squash \"test\" commits into something more descriptive)"`.
- **Upstream justification and passing CI:** Once the upstream kernel compatibility link is given and GitLab/OpenQA checks pass (`PipelineRefresh` in #1), `marmarek` approves without prose (https://github.com/QubesOS/qubes-zfs-dkms/pull/2, https://github.com/QubesOS/qubes-zfs-dkms/pull/5).
- **Rejection/closure signals:** Duplicate version bumps already committed directly on `main` (#3) or messy un-squashed commit history (#1).

## 8. Avoid

- Submitting OpenZFS kernel-module bug fixes here (patch upstream `openzfs/zfs` instead).
- Omitting the `1000:` RPM epoch on `kernel-devel` / `kernel-latest-devel` `Requires` and `Conflicts` lines (`zfs-dkms.spec.in:33-36`, `f8c56a9`).
- Removing GPG signature checking from `.qubesbuilder:8-11` (`b303ef7`) or adding `rel` bumps to spec-only PRs.

## 9. Sources

- Repository commit read: `QubesOS/qubes-zfs-dkms` `main` at `5df69e7ff0` (2026-12-03).
- Computed data: `data/git_commits.json`, , PR dataset  (6 PRs, complete).
- Links: https://github.com/QubesOS/qubes-zfs-dkms, https://github.com/openzfs/zfs
