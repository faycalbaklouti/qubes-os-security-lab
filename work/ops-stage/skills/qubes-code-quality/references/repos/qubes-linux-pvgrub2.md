# qubes-linux-pvgrub2

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c linux-pvgrub2 -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for `grub2-xen` and `grub2-xen-pvh`, which install the `pvgrub2` (Xen PV) and `pvgrub2-pvh` (Xen PVH) qube kernels under `/var/lib/qubes/vm-kernels/` so a qube can boot a kernel stored inside its own filesystem. It carries 274 patches (Fedora GRUB 2.12 base patches `0004`–`0284` plus Qubes/Xen patches at `0300+`), `grub-bootstrap.cfg`, `grub-xen.cfg`, and `extra_deps.lst`.

## 2. Code style

- **Patch numbering (`grub2-xen.spec:32-303`):** Four-digit zero-padded numbers. `0004`–`0284` are trimmed Fedora patches (`f177514`, `415be0f`); Qubes-specific Xen patches sit at `0300+` (`Patch0300: 0300-Add-Xen-parameter-parsing.patch`, `grub2-xen.spec:303`). C code inside patches follows GNU GRUB style (2-space indent, GNU braces).
- **GRUB configs (`grub-bootstrap.cfg`, `grub-xen.cfg`):** 4-space indentation inside `if ... fi` blocks (`grub-xen.cfg:1-13`), searching `/boot/xen/pvboot-x86_64.elf`, `/boot/grub/grub.cfg`, and `/boot/grub2/grub.cfg`.
- **RPM spec (`grub2-xen.spec`):** Disables LTO (`%global _lto_cflags %{nil}`), `_hardened_build`, and `_package_note_file` (`grub2-xen.spec:4-17`). Creates empty gzipped `initramfs` files so Qubes tools do not complain (`grub2-xen.spec:423-430`).

## 3. Tests and CI

No repository-local unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/` and `devel/` `gitlab-base.yml` and `gitlab-host.yml` (build, install, `allow_failure: true` repro), with `VERBOSE: 0`.
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c linux-pvgrub2 -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- **Exception to the family spec pattern:** Unlike almost every other repo in this family, `qubes-linux-pvgrub2` has **no `version` or `rel` files** and uses a plain `grub2-xen.spec` (not `.spec.in`) with hardcoded `Version: 2.12`, `Release: 4%{?dist}`, `%global tarversion 2.12` (`grub2-xen.spec:12,20-21`), and an empty static `%changelog` (`grub2-xen.spec:474`, no `@CHANGELOG@`).
- `.qubesbuilder:7-11` fetches `grub-2.12.tar.xz` verified against `grub-2.12.tar.xz.sha512` (GPG signature block commented out). `Makefile:4` reads version/release via `rpm -q --specfile grub2-xen.spec`.
- **Version bumps:** Maintainers (`marmarek`) edit `Release:`/`Version:` directly in `grub2-xen.spec` in `version X.Y-R` commits; bug-fix PRs must not bump `Release:`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (9 raw; 1 excluded AI-assisted `Add README` commit `2c5d3e48`; 8 human commits: 7 `Marek Marczykowski-Górecki`, 1 `Aaron Rainbolt`):
- **Subject length:** median 23.5 chars (24.5 non-bump), p90 28, max 48, 0 over 60, 0 trailing periods.
- **Prefixes:** 2/8 (25.0%) prefixed (`ci:`), lowercase after colon. Unprefixed subjects use sentence case (`Add Xen command line parsing`, `Import all Fedora patches`) or `version X.Y-R`.
- **Bodies & trailers:** 2/8 (25.0%) have a body (median 7 lines); 1 `Fixes QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 17 PRs (15 merged human, 1 closed-unmerged human; 1 excluded AI-assisted README [#17](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/17)):
- **Length:** Median 3 visible words, p75 16, max 572 (feature PR [#16](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/16)); 6/15 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#15](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/15) (`marmarek`, 15w): "This applies most patches from Fedora's package, see individual commits for details. Fixes QubesOS/qubes-issues#9471"
  - [#14](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/14) (`marmarek`, 16w): explains which patch was rebased and which upstreamed patch was dropped, ending with `Fixes QubesOS/qubes-issues#...`.
  - [#16](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/16) (`ArrayBolt3`): detailed feature description explaining Xen command-line parsing and GRUB environment exposure.
- **Closed-unmerged patterns:** Only 1 closed PR ([#3](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/3)), an obsolete Travis Xenial CI change.

## 7. What reviewers ask for

- **C clarity and performance inside GRUB patches:** "Save strlen to a variable to not recalculate every loop iteration." and "use `parse_flags &= ~PARSER_HIT_BACKSLASH`" ([#16](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/16))
- **Questioning whether logic belongs in C vs GRUB config:** `marmarek` challenged parsing the cmdline before GRUB config when GRUB script could handle it ([#16](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/16)).
- **CI log-size discipline:** "`VERBOSE=0` was needed, otherwise log size exceed the limit" ([#6](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/6))
- **RPM prerelease version sorting:** "missing `~` before `beta2`" ([#1](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/1))
- **Build/source-fetch verification:** `marmarek` checks CI `get-sources-extra` logs closely when `Makefile` download logic changes ([#8](https://github.com/QubesOS/qubes-linux-pvgrub2/pull/8)).

## 8. Avoid

- Converting `grub2-xen.spec` to `.spec.in` or adding `version`/`rel` files unless asked by a maintainer.
- Removing the empty gzipped `initramfs` files under `/var/lib/qubes/vm-kernels/pvgrub2{,-pvh}/` (`grub2-xen.spec:424,430`).
- Leaving unused Fedora patches behind after a rebase (`415be0f` "Remove patches that are not needed for PV(H)Grub").

## 9. Sources

- Commit read: `b39598f0530e` (`main`, 2026-11-10)
- PR dataset:  (17 PRs; 15 merged human, 1 closed-unmerged; 1 AI-assisted excluded)
- Upstream repo: https://github.com/QubesOS/qubes-linux-pvgrub2
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/` and `devel/` `gitlab-{base,host}.yml`)
