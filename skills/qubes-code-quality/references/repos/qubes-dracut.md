# qubes-dracut

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c dracut -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for `dracut` (initramfs generator) in Qubes OS dom0 (R4.1 and R4.2). It adapts Fedora's `dracut.spec` with 10 upstream/backport patches (`Patch1`–`Patch9`, `Patch17`) and a Qubes `%post` scriptlet that regenerates initramfs images missing `early_cpio` microcode. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Fedora-derived spec (`dracut.spec.in`):** Uses `%autosetup -n %{name}-%{version} -S git_am` (`line 196`)—patches must be valid `git am` patches with `From:`/`Subject:` headers. Each `PatchN:` carries an upstream PR or RHBZ URL comment directly above it (`lines 29-73`).
- **`%post` scriptlet (`dracut.spec.in:261-270`):** Checks each readable `/boot/initramfs-*.img` (`[ -r "$initrd" ] || continue` so initial OS install without initramfs succeeds) with `cpio -t early_cpio` and calls `dracut -f --kver "$kver"` when missing.
- **Source verification:** `.qubesbuilder:7-10` verifies both the GitHub tag tarball `@VERSION@.tar.gz` and `lgpl-2.1.txt` via `.sha512` files; `Makefile:31-35` mirrors this with `.UNTRUSTED` staging.

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c dracut -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `dracut.spec` for `host/rpm`. `version` (`059`) and `rel` (`5`) populate `@VERSION@` and `%global baserelease @REL@` (`dracut.spec.in:10,13-14`); `%changelog` uses `@CHANGELOG@` (`line 492`).
- Sets default generic config `hostonly="no"` in `02-generic-image.conf` (`dracut.spec.in:258`) and strips unsupported initramfs shells (`00dash`, `00mksh`, `lines 221-224`).
- **Version bumps:** Maintainers (`marmarek`, 3/3 recent bumps) handle `version X-R` commits.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`8` human commits, last commit 2024-10-10; 7 `Marek Marczykowski-Górecki`, 1 `Pavel Valena`):
- **Subject length:** median 33.5 chars (41.5 non-bump), p90 51, max 54, 0 over 60.
- **Prefixes:** 0/8 prefixed; imperative sentence case (`Fix post-install script for initial OS installation`, `Update checksum of lgpl-2.1.txt`).
- **Bodies & trailers:** 3/8 (37.5%) have a 1-line body; 1 bare `QubesOS/qubes-issues#N`. Median 1 file changed.

## 6. PR descriptions

From all 2 PRs (1 merged human, 1 closed-unmerged duplicate; 0 excluded):
- **Length:** Median 12 visible words, p75 12, max 12; 0 empty, 0 headings, 0 folds.
- **Real merged example:**
  - [#1](https://github.com/QubesOS/qubes-dracut/pull/1) (`marmarek`, 12w): "The file changed - instead of FSF address now it has an URL."
- **Closed-unmerged pattern:** [#2](https://github.com/QubesOS/qubes-dracut/pull/2) (`agavistas`) duplicated [#1](https://github.com/QubesOS/qubes-dracut/pull/1) (`marmarek`: "Fixed with #1 already").

## 7. What reviewers ask for

Check open PRs and recent commits before filing duplicate checksum/build fixes ([#2](https://github.com/QubesOS/qubes-dracut/pull/2)); verify `qb package fetch` and `dracut` RPM install cleanly.

## 8. Avoid

- Adding patches without `git am`-compatible headers (`%autosetup -S git_am` in `dracut.spec.in:196` rejects plain diffs).
- Removing the `[ -r "$initrd" ] || continue` guard in `%post` (`dracut.spec.in:264`) or changing `hostonly="no"` (`line 258`).
- Bumping `version`/`rel` in non-release PRs.

## 9. Sources

- Commit read: `c695d135c9fd` (`main`, 2024-10-10)
- PR dataset:  (2 PRs; 1 merged human, 1 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-dracut
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
