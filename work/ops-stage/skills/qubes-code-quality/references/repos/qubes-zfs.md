# qubes-zfs

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c zfs -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Pure RPM packaging repository for OpenZFS userspace utilities (`zfs`) in Qubes OS 4.3 dom0. It contains only `.qubesbuilder`, `.gitlab-ci.yml`, `version`, `rel`, `zfs-key.asc`, and `zfs.spec.in` (synced from upstream OpenZFS `rpm/generic/zfs.spec.in`), with no Qubes-authored source code or patch files. See the [family guide](../families/packaging-system.md) for shared RPM system-packaging conventions.

## 2. Code style

- **Packaging-only (`zfs.spec.in`):** Follows upstream OpenZFS `rpm/generic/zfs.spec.in` closely (`zfs.spec.in:1-601`, [#1](https://github.com/QubesOS/qubes-zfs/pull/1)); keep Qubes deltas minimal so syncing with upstream stays trivial (`d24578e` "Sync spec with upstream").
- **Fedora 42+ sbin merge guard:** Preserve `%if 0%{?fedora} >= 42` around `_sbindir` (`zfs.spec.in:3-6`).
- **Source verification:** `.qubesbuilder:8-11` verifies GitHub release tarballs against `.tar.gz.asc` using `zfs-key.asc`; no legacy `Makefile` or `Makefile.builder` exists.

## 3. Tests and CI

No repository-local tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-base.yml` and `r4.3/gitlab-host.yml` (build, install, and `allow_failure: true` repro on `host-fc41`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c zfs -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `zfs.spec` (from `zfs.spec.in`) for `host/rpm`. `version` (`2.4.5`) and `rel` (`1`) populate `Version: @VERSION@` and `Release: @REL@%{?dist}` (`zfs.spec.in:98-99`); `%changelog` uses `@CHANGELOG@` (`zfs.spec.in:601`).
- **Version bumps (family exception):** Unlike most Qubes repos where only maintainers bump `version`/`rel`, community contributors actively submit upstream OpenZFS update PRs that update `version` and `rel` directly (`strategictraveler`, 3/4 PRs: [#2](https://github.com/QubesOS/qubes-zfs/pull/2), [#3](https://github.com/QubesOS/qubes-zfs/pull/3), [#4](https://github.com/QubesOS/qubes-zfs/pull/4)). Non-update spec fixes should still leave `version`/`rel` untouched.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (13 commits, all human: 10 by `Marek Marczykowski-Górecki`, 3 by `strategictraveler`):
- **Subject length:** median 15 chars (20 non-bump), p90 21, max 23, 0 over 60, 0 trailing periods.
- **Prefixes:** 1/13 (7.7%) prefixed (`ci:`). 9/13 are `version X.Y.Z-R`; remaining unprefixed subjects use imperative sentence case (`Sync spec with upstream`, `Add initial packaging`).
- **Bodies & trailers:** 3/13 (23.1%) have a body (median 2 lines); 1 bare `QubesOS/qubes-issues#N`. Median 1 file changed (p90 2); 0 fixups, 0 reverts.

## 6. PR descriptions

From all 4 PRs (4 merged human, 0 closed-unmerged, 0 excluded):
- **Length:** Median 0 visible words, p75 0, max 6; 3/4 empty (version-bump PRs). 0 headings, 0 folds, 0 bullets.
- **Real merged examples:**
  - [#1](https://github.com/QubesOS/qubes-zfs/pull/1) (`marmarek`, 6w): "Based on https://github.com/openzfs/zfs/blob/.../rpm/generic/zfs.spec.in QubesOS/qubes-issues#9549"
  - [#4](https://github.com/QubesOS/qubes-zfs/pull/4) (`strategictraveler`, 0w): single commit `version 2.4.4-1` bumping `version`.

## 7. What reviewers ask for

No substantive code-review critiques in the 4 PRs; `marmarek` merged clean OpenZFS version bumps directly after green CI (commenting `PipelineRetryFailed` on transient CI failures in [#2](https://github.com/QubesOS/qubes-zfs/pull/2) and [#3](https://github.com/QubesOS/qubes-zfs/pull/3)).

## 8. Avoid

- Diverging unnecessarily from upstream OpenZFS `rpm/generic/zfs.spec.in`.
- Switching from `.asc` GPG verification to unsigned tarballs, or re-adding legacy `Makefile`/`Makefile.builder` files.
- Overriding `_sbindir` on Fedora 42+ (`zfs.spec.in:1-6`).

## 9. Sources

- Commit read: `b6b27b0ea413` (`main`, 2026-12-04)
- PR dataset:  (4 PRs; 4 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-zfs
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host}.yml`)
