# qubes-grubby-dummy

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Ruby |
| Test | `./qb -c grubby-dummy -d vm-fc41 package fetch prep build` (no CI in the repository) |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Tiny 6-file VM RPM meta-package (`grubby-dummy`, `BuildArch: noarch`) that obsoletes and provides `grubby = 1000:%{version}` to remove `grubby` from Qubes Fedora templates. It contains no source code, patches, or CI config. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Packaging-only (`grubby-dummy.spec.in`, 24 lines):** Plain RPM tags with single-space separation, empty `%prep`, `%install`, and `%files` sections (`grubby-dummy.spec.in:17-21`), and `Obsoletes: grubby < %{version}` + `Provides: grubby = 1000:%{version}` (`lines 11-12`).

## 3. Tests and CI

**No `.gitlab-ci.yml`** (the only repository among the 27 with no CI configuration at all) and no tests.
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c grubby-dummy -d vm-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-6` targets `vm/rpm` (`grubby-dummy.spec`) with `source: create-archive: false` (no source tarball).
- `version` (`9.0.0`) and `rel` (`4`) expand `@VERSION@` and `@REL@%{?dist}` (`spec.in:2-3`); `%changelog` uses `@CHANGELOG@` (`spec.in:24`). Maintainers (`marmarek`, `fepitre`) handle bumps.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`9` human commits, last commit 2023-11-20; 5 `Frédéric Pierret (fepitre)`, 4 `Marek Marczykowski-Górecki`):
- **Subject length:** median 26 chars, p90 32, max 40, 0 over 60.
- **Prefixes:** 2/9 (22.2%) prefixed (`.qubesbuilder:`, `spec:`).
- **Bodies & trailers:** 2/9 have a 1-line body; 1 bare `QubesOS/qubes-issues#N`. Median 1 file changed.

## 6. PR descriptions

From all 2 PRs (2 merged human, both by `fepitre`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 6 visible words, p75 9, max 9; 0 empty, 0 headings, 0 folds.
- **Real merged examples:**
  - [#2](https://github.com/QubesOS/qubes-grubby-dummy/pull/2) (`fepitre`, 8w): "Add builds for R4.2 with Qubes Builder v2"
  - [#1](https://github.com/QubesOS/qubes-grubby-dummy/pull/1) (`fepitre`, 3w): "QubesOS/qubes-issues#5075"

## 7. What reviewers ask for

No review comments across the 2 PRs; keep changes minimal and verify VM RPM install/obsoletes cleanly against `grubby`.

## 8. Avoid

- Dropping `create-archive: false` from `.qubesbuilder:6` or removing `%{?dist}` from `Release:` (`grubby-dummy.spec.in:3`).
- Lowering the epoch (`1000:`) in `Provides: grubby = 1000:%{version}` (`line 12`).

## 9. Sources

- Commit read: `37a8dd883eba` (`main`, 2023-11-20)
- PR dataset:  (2 PRs; 2 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-grubby-dummy
