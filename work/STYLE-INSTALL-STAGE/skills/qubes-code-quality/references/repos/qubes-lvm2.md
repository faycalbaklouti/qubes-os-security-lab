# qubes-lvm2

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c lvm2 -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for `lvm2` and `device-mapper` userspace tools in Qubes OS dom0 (R4.3 and `devel`). It tracks Fedora's `lvm2.spec` cleanly with zero out-of-tree patches at HEAD (`1775316` "Drop all the patches") and ships no custom source code. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Fedora-derived spec (`lvm2.spec.in`):** Keep layout aligned with Fedora's `lvm2.spec`. Feature flags are declared at the top as `%global enable_* 1` (`lvm2.spec.in:3-12`).
- **Paired `device_mapper_version` macro (`lvm2.spec.in:1,37-41`):** `%global device_mapper_version 1.02.212` controls `Version:` for all `device-mapper*` subpackages (`lvm2.spec.in:524,558,574,589,622,637`). Update `device_mapper_version` whenever bumping `lvm2` (fixed after an omission in `0620a00` "Fix device-mapper version").
- **Modern RPM patch syntax:** Avoid obsolete `%patchN` syntax (`a81beef` "rpm: avoid using obsolete %patchN").
- **Source verification:** `.qubesbuilder:7-11` verifies `LVM2.@VERSION@.tgz` via `LVM2.@VERSION@.tgz.sha512` (switched from expired upstream `.asc` key in `eca31a2`, leaving `mcsontos-key.asc` commented out).

## 3. Tests and CI

No repository-local unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/` and `devel/` `gitlab-base.yml` and `gitlab-host.yml` (build, install, `allow_failure: true` repro).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c lvm2 -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `lvm2.spec` (from `lvm2.spec.in`) for `host/rpm`.
- `version` (`2.03.38`) and `rel` (`2`) expand `@VERSION@` and `@REL@` (`lvm2.spec.in:45-46`); `%changelog` uses `@CHANGELOG@` (`lvm2.spec.in:671`).
- **Version bumps:** Maintainers (`marmarek`, 9/9 recent bumps) bump `version`, `rel`, `.sha512`, and `device_mapper_version` in release/update commits. Non-update PRs must not bump `version` or `rel`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (8 human commits, all by `Marek Marczykowski-Górecki`; 0 excluded):
- **Subject length:** median 22.5 chars (26 non-bump), p90 33, max 51, 0 over 60, 0 trailing periods.
- **Prefixes:** 2/8 (25.0%) prefixed (`ci:`, `rpm:`), lowercase after colon. Unprefixed subjects use sentence case (`Fix device-mapper version`, `Drop all the patches`, `Update to 2.03.38`) or `version X.Y.Z-R`.
- **Bodies & trailers:** 3/8 (37.5%) have a body (median 2 lines); 1 bare `QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 6 PRs (5 merged human, 1 closed-unmerged human; 0 excluded):
- **Length:** Median 13 visible words, p75 27, max 28; 1/5 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#6](https://github.com/QubesOS/qubes-lvm2/pull/6) (`marmarek`, 27w): names the exact Fedora SRPM base (`lvm2-2.03.38-2.fc44.src`) and the key upstream fix included.
  - [#1](https://github.com/QubesOS/qubes-lvm2/pull/1) (`DemiMarie`, 13w): "Previously, this was not allowed, which broke legitimate uses. Fixes QubesOS/qubes-issues#7344."
  - [#2](https://github.com/QubesOS/qubes-lvm2/pull/2) (`DemiMarie`, 28w): short two-sentence summary of warning cleanup and error-handling hardening.
- **Closed-unmerged patterns:** Only 1 closed PR ([#5](https://github.com/QubesOS/qubes-lvm2/pull/5)), closed by `marmarek` as no longer needed once Fedora's version caught up.

## 7. What reviewers ask for

- **Preserve dom0 isolation from untrusted VM block devices:** Contributors explicitly justify why LVM scan rules still avoid dom0 scanning untrusted VM data ([#4](https://github.com/QubesOS/qubes-lvm2/pull/4), [#1](https://github.com/QubesOS/qubes-lvm2/pull/1)).
- **Sync against Fedora SRPMs and run openQA:** Maintainers verify LVM2 changes through openQA ([#2](https://github.com/QubesOS/qubes-lvm2/pull/2)) and cite the exact Fedora SRPM when rebasing ([#6](https://github.com/QubesOS/qubes-lvm2/pull/6)).

## 8. Avoid

- Updating `version` without also checking and bumping `%global device_mapper_version` in `lvm2.spec.in:1` (`0620a00`).
- Reintroducing deprecated `%patchN` macros (`a81beef`) or unsigned downloads.
- Carrying local patches that have already landed in the target upstream LVM2 release (`1775316`).

## 9. Sources

- Commit read: `71e3c838dfdd` (`main`, 2026-11-04)
- PR dataset:  (6 PRs; 5 merged human, 1 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-lvm2
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/` and `devel/` `gitlab-{base,host}.yml`)
