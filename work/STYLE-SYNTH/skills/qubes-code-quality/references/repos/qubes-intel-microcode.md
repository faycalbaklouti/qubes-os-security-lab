# qubes-intel-microcode

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c intel-microcode -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the `%post` scriptlet that rebuilds initramfs images; version bumps come with their checksums |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for Intel CPU microcode (`microcode_ctl`, `Epoch: 3`) in Qubes OS dom0 (R4.2 and R4.3). It unpacks Intel's official `Intel-Linux-Processor-Microcode-Data-Files` archive via `Makefile.ucode` into `/lib/firmware/intel-ucode` and ensures `ucode=scan` is enabled for Xen boot. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Packaging-only (`microcode_ctl.spec.in`, `Makefile.ucode`):** Minimal 10-file repo. `microcode_ctl.spec.in:37-38` overrides `MICROCODE_INTEL=microcode-%{microcode_version}.tar.gz` on the `make` invocation (`Makefile.ucode:10` holds a stale default).
- **`%post` scriptlet (`microcode_ctl.spec.in:47-72`):** Rebuilds existing `/boot/initramfs-*.img` via `dracut -f` (skipping initial install when `/boot/initramfs-$(uname -r).img` does not exist yet), updates `/boot/efi/EFI/qubes/` copies if present, and appends `ucode=scan` to `/boot/efi/EFI/qubes/xen.cfg` or `/etc/default/grub` (followed by `grub2-mkconfig`).
- **Source verification:** `.qubesbuilder:7-8` verifies GitHub release tarballs via `microcode-@VERSION@.tar.gz.sha512`; `Makefile:25-29` mirrors this with `.UNTRUSTED` staging and `sha512sum --status -c`.

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.2/` and `r4.3/` `gitlab-base.yml` and `gitlab-host.yml` (build, install, `allow_failure: true` repro).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c intel-microcode -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `microcode_ctl.spec` for `host/rpm` (`ExclusiveArch: %{ix86} x86_64`, `spec.in:19`).
- **Version quirks:** Has `version` (`20261110`) and **no `rel` file**. `microcode_ctl.spec.in:11-13` sets `Version: 2.1.%{microcode_version}`, hardcoded `Release: 58.qubes1%{?dist}`, and `Epoch: 3`. `%changelog` uses `@CHANGELOG@` (`spec.in:75`).
- **Version bumps:** Every update updates `version`, replaces `microcode-<old>.tar.gz.sha512` with `microcode-<new>.tar.gz.sha512` (median 3 files changed), and is done by maintainers (`marmarek`, 9/10; `Simon Gaiser`, 1/10).

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (10 human commits: 9 `Marek Marczykowski-Górecki`, 1 `Simon Gaiser`; 0 excluded):
- **Subject length:** median 16 chars, p90 18, max 18, 0 over 60, 0 trailing periods.
- **Prefixes:** 0/10 prefixed. Subjects follow `version YYYYMMDD` (5) or `Update to YYYYMMDD` (5).
- **Bodies & trailers:** 0/10 have bodies. Median 3 files changed (add new `.sha512`, delete old `.sha512`, update `version`); 0 fixups, 0 reverts.

## 6. PR descriptions

From all 15 PRs (14 merged human, 1 closed-unmerged human; 0 excluded):
- **Length:** Median 3 visible words, p75 7, max 52; 5/14 empty. 0 headings, 0 folds.
- **Structure:** Routine microcode updates carry an empty body or one sentence noting the upstream change or issue reference (`QubesOS/qubes-issues#N`).
- **Real merged examples:**
  - [#8](https://github.com/QubesOS/qubes-intel-microcode/pull/8) (`zpc0`, 7w): "This release deletes buggy Tiger Lake microcode."
  - [#6](https://github.com/QubesOS/qubes-intel-microcode/pull/6) (`zpc0`, 4w): "Related issue: QubesOS/qubes-issues#5897"
  - [#15](https://github.com/QubesOS/qubes-intel-microcode/pull/15) (`HW42`, 0w): single commit `Update to 20250812` bumping `version` and `.sha512`.
- **Closed-unmerged patterns:** Only 1 closed PR ([#2](https://github.com/QubesOS/qubes-intel-microcode/pull/2)), superseded by [#3](https://github.com/QubesOS/qubes-intel-microcode/pull/3) due to a licensing change in Intel's tarball.

## 7. What reviewers ask for

No critical review pushback in the 15 PRs; clean upstream microcode update PRs (`version` + `.sha512` swap) from regular contributors (`HW42`, `zpc0`) are merged directly after green CI. Watch upstream Intel microcode license terms ([#3](https://github.com/QubesOS/qubes-intel-microcode/pull/3)).

## 8. Avoid

- Leaving old `microcode-*.tar.gz.sha512` files behind when updating `version`.
- Lowering `Epoch: 3` or breaking the `2.1.%{microcode_version}` Version scheme (breaks upgrades over Fedora's `microcode_ctl`).
- Running `dracut` unconditionally during initial OS install (`microcode_ctl.spec.in:50` guards on `/boot/initramfs-$(uname -r).img`).

## 9. Sources

- Commit read: `0968cfa9b7f4` (`main`, 2026-11-16)
- PR dataset:  (15 PRs; 14 merged human, 1 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-intel-microcode
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.2/` and `r4.3/` `gitlab-{base,host}.yml`)
