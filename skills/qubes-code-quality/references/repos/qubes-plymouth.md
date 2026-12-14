# qubes-plymouth

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c plymouth -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for `plymouth` (graphical boot splash and LUKS passphrase logger) in Qubes OS dom0 (R4.1 and R4.2, default branch `master`). It adapts Fedora's `plymouth.spec` with 8 upstream/backport patches (`patch1`–`patch6`, `Patch11`–`Patch12`, notably SimpleDRM and `display_prompt`/`String.Length`) and `charge.plymouth`. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Fedora-derived spec (`plymouth.spec.in`, 406 lines):** Uses `%autosetup -p1` (`line 220`) followed by `autoreconf --install --symlink -Wno-portability` (`line 221`) and switches the default theme from `spinner` to `bgrt` (`line 223`). Note mixed `patch1:`..`patch6:` (lowercase, Fedora upstream cherry-picks) and `Patch11:`..`Patch12:` (Qubes/prompt patches, `lines 12-20`).
- **Source verification:** `.qubesbuilder:7-8` verifies `plymouth-@VERSION@.tar.bz2` via `.sha512`; `Makefile` mirrors this (GPG verification commented out at `Makefile:21-35`).

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c plymouth -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `plymouth.spec` for `host/rpm`. Default branch is `master` (also mirrored to `main`/`release4.2`).
- `version` (`22.02.122`) and `rel` (`4`) expand `@VERSION@` and `@REL@%{?dist}` (`spec.in:3-4`); `%changelog` uses `@CHANGELOG@` (`spec.in:406`). Maintainers (`marmarek`) handle updates.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`5` human commits, last commit 2023-02-11, all by `Marek Marczykowski-Górecki`):
- **Subject length:** median 29 chars (36 non-bump), p90 63, max 63 (1 over 60: initial Fedora import).
- **Prefixes:** 0/5 prefixed; imperative sentence case (`Update to 22.02.122`, `Backport patches related to password prompt`).
- **Bodies & trailers:** 2/5 (40.0%) have a body (median 4.5 lines); 2 bare `QubesOS/qubes-issues#N`. Median 4 files changed.

## 6. PR descriptions

From the 1 PR on GitHub (1 merged human [#1](https://github.com/QubesOS/qubes-plymouth/pull/1) by `marmarek`; 0 closed-unmerged, 0 excluded):
- **Length:** 14 visible words, 0 headings, 0 folds, 1 bullet list of upstream freedesktop.org commit links.
- **Real merged example:**
  - [#1](https://github.com/QubesOS/qubes-plymouth/pull/1) (`marmarek`, 14w): lists the upstream Plymouth commits backported for password-prompt support and notes their upstream merge status.

## 7. What reviewers ask for

No review critiques on the single PR; cite exact upstream freedesktop.org Plymouth commits when backporting patches ([#1](https://github.com/QubesOS/qubes-plymouth/pull/1)) and test LUKS passphrase prompts on dom0.

## 8. Avoid

- Dropping Qubes password-prompt patches (`Patch11`, `Patch12`) or SimpleDRM patches (`patch4`–`patch6`) without verifying LUKS prompt rendering on live dom0.
- Leaving stale `.sha512` checksum files behind (note `plymouth-e31c81f.tar.gz.sha512` is already a stale leftover from 0.9.4).

## 9. Sources

- Commit read: `6d714f2b1f42` (`master`, 2023-02-11)
- Upstream repo: https://github.com/QubesOS/qubes-plymouth
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
