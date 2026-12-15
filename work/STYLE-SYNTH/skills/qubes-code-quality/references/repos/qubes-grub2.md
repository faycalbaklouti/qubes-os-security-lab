# qubes-grub2

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Shell, C |
| Test | `./qb -c grub2 -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for the Qubes OS dom0 GRUB2 bootloader (`grub2`, `Epoch: 1000`, `efi_vendor qubes`). It tracks Fedora's `grub2` package closely (216 Fedora patches `0000`–`0418` plus 2 Qubes-specific patches `1001`–`1002`), along with kernel-install hooks (`20-grub.install`, `99-grub-mkconfig.install`), `sbat.csv.in`, and `strtoull_test.c`.

## 2. Code style

- **Patch numbering (`grub2.spec.in:707-924`):** Four-digit zero-padded numbers. `0000`–`0499` are Fedora's patch stack (synced wholesale during rebases, e.g. `a5cc7a2` "Update patches based on grub2-2.12-58.fc44"); `1000+` are Qubes-specific patches (`Patch1001`, `Patch1002`, `grub2.spec.in:923-924`).
- **C code inside patches & `strtoull_test.c`:** Upstream GNU GRUB style (2-space indentation, GNU brace indentation, space before `(` in calls/declarations, `strtoull_test.c:24-45`).
- **Shell install hooks (`20-grub.install`, `99-grub-mkconfig.install`):** Fedora-origin `#!/bin/bash`, 4-space indentation, `[[ ... ]]` tests.
- **RPM spec (`grub2.spec.in`):** Disables LTO (`%global _lto_cflags %{nil}`), hardened build, and package notes (`grub2.spec.in:4-11`); sets `%global efi_vendor qubes` (`grub2.spec.in:13`), SPDX license (`GPL-3.0-or-later`, `grub2.spec.in:21`, commit `33131b9`), and empty main package for debuginfo deps (`3ca0694`).

## 3. Tests and CI

No repository-local unit test suite or linter runs in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml` (build, install, `allow_failure: true` repro), and `r4.3/gitlab-host-openqa.yml`, with `VERBOSE: 0` (`.gitlab-ci.yml:1-9`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c grub2 -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-10` builds `grub2.spec` for `host/rpm` and verifies `grub-2.12.tar.xz` via `.sig` + `grub2-key.asc` (note `.qubesbuilder:7-8` hardcodes `2.12` rather than `@VERSION@`; check both when bumping upstream GRUB).
- `version` (`2.12`), `rel` (`1`), `Epoch: 1000` (`grub2.spec.in:17-19`); `%changelog` uses `@CHANGELOG@` (`grub2.spec.in:1475`).
- **Version bumps:** Maintainers (`marmarek`) bump `version`/`rel` in `version X.Y-R` commits; Fedora rebase PRs update `version`/patches together (`a5cc7a2`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (10 human commits: 5 `Yanase Yuki`, 4 `Marek Marczykowski-Górecki`, 1 `Szymon Acedański`; 0 excluded):
- **Subject length:** median 25 chars (29 non-bump), p90 42, max 52, 0 over 60, 0 trailing periods.
- **Prefixes:** 3/10 (30.0%) prefixed (`rpm:`, `ci:`, `grub2-efi:`), lowercase after colon. Unprefixed commits mix sentence case (`marmarek`/`Szymon`) and lowercase (`Yanase Yuki`: `drop SPARC support`, `use SPDX compatible license name`).
- **Bodies & trailers:** 6/10 (60.0%) have a body (median 3 lines); 1 `Fixes`, 1 bare `QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 21 PRs (18 merged human, 2 closed-unmerged human, 1 open human; 0 excluded):
- **Length:** Median 12 visible words, p75 28, max 178; 3/18 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#21](https://github.com/QubesOS/qubes-grub2/pull/21) (`accek-itl`, 28w): explains renumbering to match `grub2-2.12-58.fc44`, dropping upstreamed patches, and dropping TrenchBoot patches.
  - [#22](https://github.com/QubesOS/qubes-grub2/pull/22) (`marmarek`, 32w): explains why Fedora's debuginfo automagic requires an empty main package.
  - [#14](https://github.com/QubesOS/qubes-grub2/pull/14) (`rustybird`, 4w): "Fixes QubesOS/qubes-issues#7542 Fixes QubesOS/qubes-issues#8363"
- **Closed-unmerged patterns:** Blindly importing harmful Fedora patches such as `os-prober` ([#9](https://github.com/QubesOS/qubes-grub2/pull/9)) or changes already subsumed by a Fedora rebase ([#8](https://github.com/QubesOS/qubes-grub2/pull/8)).

## 7. What reviewers ask for

- **Audit Fedora patches instead of importing blindly:** "A bunch of them are outright harmful, like the re-enabling os-prober" ([#9](https://github.com/QubesOS/qubes-grub2/pull/9)); catch stray hunks referencing excluded patches ([#21](https://github.com/QubesOS/qubes-grub2/pull/21)).
- **Split independent risk levels:** "Can you split this into two commits or even two PRs?" ([#14](https://github.com/QubesOS/qubes-grub2/pull/14))
- **Drop already-upstreamed hunks & check C edge cases in patches:** `marmarek` and `meithecatte` reviewed overflow checks, command help text, and upstreamed patches line-by-line ([#13](https://github.com/QubesOS/qubes-grub2/pull/13)).
- **Keep CI log size bounded:** "Travis build fails, because of too much output. This is why previously there was `VERBOSE=0`." ([#4](https://github.com/QubesOS/qubes-grub2/pull/4)).

## 8. Avoid

- Placing Qubes-specific patches in Fedora's `0000`–`0499` range instead of `1000+` (`grub2.spec.in:923-924`).
- Dropping `%global efi_vendor qubes`, `Epoch: 1000`, or the empty main package (`3ca0694`) during a Fedora rebase.
- Forgetting to update the hardcoded tarball version in `.qubesbuilder:7-8` when bumping upstream GRUB.

## 9. Sources

- Commit read: `a5cc7a29b574` (`main`, 2026-07-06)
- PR dataset:  (21 PRs; 18 merged human, 2 closed-unmerged, 1 open)
- Upstream repo: https://github.com/QubesOS/qubes-grub2
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host,host-openqa}.yml`)
