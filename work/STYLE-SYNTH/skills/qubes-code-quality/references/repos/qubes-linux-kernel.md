# qubes-linux-kernel

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Shell |
| Test | `./qb -c linux-kernel -d host-fc41 package fetch prep build`; `./gen-config config-base config-qubes` for Kconfig changes |
| Lint | none in CI |
| Reuse | `PatchN:` lines in `kernel.spec.in` (not `series.conf`), `##` comments in `config-qubes`, `gen-config`'s exact-match check |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Packaging repository for the Qubes OS dom0 and default VM Linux kernels (`kernel-latest` on `main`, `kernel` LTS on `stable-*` branches), plus out-of-tree kernel module submodules (`dummy-psu`, `dummy-backlight`, `v4l2loopback`). It contains `kernel.spec.in`, Kconfig layers (`config-base`, `config-qubes`, `config-qubes-minimal`, `config-rust`), out-of-tree patches, and config/update helper scripts.

## 2. Code style

- **Patches & spec (`kernel.spec.in`):** Patches are listed directly as `PatchN:` in `kernel.spec.in:138-155` and applied via `%autopatch -p1` (`kernel.spec.in:186`). Do **not** edit `series.conf`, `apply-patches`, or `guards`—`series.conf` is an unused legacy leftover ([#1344](https://github.com/QubesOS/qubes-linux-kernel/pull/1344)). `kernel-devel.spec` is a dummy stub that exits 1 (`kernel-devel.spec:26-28`).
- **Kconfig layers (`config-qubes`, `config-rust`, `config-qubes-minimal`):** Use `##` (double hash) for comments; `gen-config:43` strips `^##` lines while keeping `# CONFIG_FOO is not set` as active Kconfig directives. Every option in `config-qubes` is verified to survive `make alldefconfig` by `gen-config:50-57` (non-matching options fail the build).
- **Shell scripts (`gen-config`, `update-sources`, `get-fedora-latest-config`, `mod-sign.sh`):** Bash (`#!/bin/bash`), 4-space indentation (`# vim: set ts=4 sw=4 sts=4 et :` in `update-sources:2`, `get-fedora-latest-config:2`), `set -eu -o pipefail` (`gen-config:18`), `trap 'exit_clean'` cleanup (`update-sources:58`).
- **Python (`kernel-updater.py`):** 4-space indentation, single quotes, `argparse`, `packaging.version`, no type annotations, no black/pylint CI job.
- **Untrusted source verification:** `.qubesbuilder:11-20` verifies upstream `.tar.xz` against `.tar.sign` with `uncompress: true` using `kernel.org-1-key.asc` and `kernel.org-2-key.asc`. `Makefile:67-75` decompresses untrusted `.tar.xz.UNTRUSTED` inside a disposable VM via `qvm-run-vm --no-gui --dispvm` when available before `gpgv` verification.

## 3. Tests and CI

No unit test or linter job runs in CI (`.gitlab-ci.yml` does not include `common.yml`). CI includes `r4.2/` and `r4.3/` `gitlab-base.yml`, `gitlab-host-build.yml`, and `gitlab-host-openqa.yml` (notice `gitlab-host-install.yml` and `gitlab-host-repro.yml` are omitted—kernels are tested via openQA).
- Build and verify Kconfig merge locally via `qubes-builderv2`:
  ```sh
  ./qb -c linux-kernel -d host-fc41 package fetch prep build
  ```
- Verify Kconfig changes standalone in a Linux source tree:
  ```sh
  ./gen-config config-base config-qubes
  ```
- Maintainers run hardware openQA tests via PR comment `openQArun` (or `openQArun MACHINE=hw5,hw6,hw8 VERSION=4.3`, [#1275](https://github.com/QubesOS/qubes-linux-kernel/pull/1275)). Watch CI artifact size limits (~1 GB, [#1102](https://github.com/QubesOS/qubes-linux-kernel/pull/1102)).

## 4. Packaging

- `.qubesbuilder` builds `kernel.spec` (from `kernel.spec.in`) for `host/rpm` with submodules `dummy-psu`, `dummy-backlight`, and `v4l2loopback` (`.qubesbuilder:1-9`). `Epoch: 1000` (`kernel.spec.in:60`); `%changelog` uses `@CHANGELOG@` (`kernel.spec.in:660`).
- `version` (`7.3.7`) and `rel` (`2`) expand `@VERSION@` and `@REL@` (`kernel.spec.in:6-8`). For `-rc` kernels, follow `README.md:4-8`: switch `.qubesbuilder` to the git-url block.
- `kernel.spec.in:20` sets `%define name_suffix -latest` on `main` (empty on `stable-*` LTS branches). Modules are signed post-strip via `mod-sign.sh` (`kernel.spec.in:256-269`).
- **Version bumps:** Maintainers (`marmarek`) and `fepitre-bot` handle routine upstream kernel updates (`version X.Y.Z-R`); do not bump `version` or `rel` in bug-fix PRs.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (117 raw; 40 `fepitre-bot` and 3 excluded AI-assisted commits removed; 74 human commits, 60 by `Marek Marczykowski-Górecki`, 8 by `Yanase Yuki`, 2 by `Demi Marie Obenour`):
- **Subject length:** median 28 chars (32 excluding 19 version bumps), p90 58 chars, 3 over 60, 1 trailing period.
- **Prefixes:** Only 6/74 (8.1%) carry a prefix (`rpm:`, `kernel.spec.in:`, `v4l2loopback:`), lowercase after the colon. Unprefixed subjects use imperative sentence case (46/68; 19 are `version X.Y.Z-R`).
- **Bodies & trailers:** 37/74 (50.0%) have a body (median 2 non-empty lines). Issue links use `Fixes QubesOS/qubes-issues#N` (4) or bare `QubesOS/qubes-issues#N` (2).
- **Granularity:** Median 1 file changed (p90 3). 0 fixups, 7 reverts (reverting backports once merged upstream or causing regressions).

## 6. PR descriptions

From 200 recently updated PRs (171 excluded: 168 `fepitre-bot`, 3 `faycalbaklouti`; 17 merged human, 9 closed-unmerged human, 3 open human):
- **Length:** Median 12 visible words, p75 29, p90 37, max 49; 3/17 (17.6%) empty. 0 headings, 0 folds, 0 code blocks, 2 bullet lists.
- **Structure:** 1–3 concise plain sentences explaining the hardware/driver/packaging cause and fix, with an issue link when applicable (3/17). Keep our PRs concise above the fold, with full test traces folded in `<details>` and `[kind:priority]` in the title.
- **Real merged examples:**
  - [#1380](https://github.com/QubesOS/qubes-linux-kernel/pull/1380) (`Totodile999`, 49w): "Intel I219-V (rev 10) Ethernet Controller (8086:15BC) contains the same reset quirk behavior as I219LM."
  - [#1326](https://github.com/QubesOS/qubes-linux-kernel/pull/1326) (`zpc0`, 17w): "OpenSSL 4.0 removed engine support. Fedora 45+ will use OpenSSL 4.x, so prepare for it."
  - [#1144](https://github.com/QubesOS/qubes-linux-kernel/pull/1144) (`marmarek`, 37w): explains why Linux 6.15 broke `cp` of `include` and the parent-dir fix.
- **Closed-unmerged patterns:** Editing unused `series.conf` or broken hardware quirks ([#1344](https://github.com/QubesOS/qubes-linux-kernel/pull/1344)), untested/redundant/debug Kconfig options ([#416](https://github.com/QubesOS/qubes-linux-kernel/pull/416), [#705](https://github.com/QubesOS/qubes-linux-kernel/pull/705)), wrong subpackage or oversized debuginfo ([#1192](https://github.com/QubesOS/qubes-linux-kernel/pull/1192)), and DoS-only or maintainer-applied XSA PRs (counterexample [#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427)).

## 7. What reviewers ask for

- **Edit `kernel.spec.in`, not `series.conf`:** "`series.conf` is not used anymore ... now patches are listed directly in kernel.spec.in." ([#1344](https://github.com/QubesOS/qubes-linux-kernel/pull/1344))
- **Verify Kconfig options against `config-base` and target kernel:** "Have you tested it? Also, I'm not sure about debug options." ([#416](https://github.com/QubesOS/qubes-linux-kernel/pull/416)); "`CONFIG_DRM_AMD_DC_HDCP` doesn't exist anymore" ([#705](https://github.com/QubesOS/qubes-linux-kernel/pull/705))
- **Check necessity against upstream kernel code:** "I don't think this is necessary. Both places ... already switch to providers on openssl >= 3.0" ([#1326](https://github.com/QubesOS/qubes-linux-kernel/pull/1326))
- **Subpackage placement and size:** "Why as part of qubes-vm sub-package?" ([#1192](https://github.com/QubesOS/qubes-linux-kernel/pull/1192)); "CI fails because debuginfo package is over 1GB" ([#1102](https://github.com/QubesOS/qubes-linux-kernel/pull/1102))
- **Official XSA matching:** "checked to match the official patches" ([#1426](https://github.com/QubesOS/qubes-linux-kernel/pull/1426)); DoS-only XSAs wait for stable releases ([#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427)).

## 8. Avoid

- Adding patches to `series.conf` instead of `PatchN:` in `kernel.spec.in`.
- Opening PRs for DoS-only XSAs or XSAs the maintainer applies directly ("Since XSA-547 is a DoS only, it will go through normal stable update later.", [#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427)).
- Enabling untested Kconfig hardening/debug options already set in `config-base` or unsuitable for production kernels ([#416](https://github.com/QubesOS/qubes-linux-kernel/pull/416)).
- Using single `#` for prose comments in `config-qubes` (always use `##`), or breaking `gen-config`'s exact-match verification.
- Touching `version` or `rel` in non-update PRs.

## 9. Sources

- Commit read: `e5a69ec5ac2d` (`main`, 2026-12-10)
- PR dataset:  (200 most recently updated PRs; 17 merged human, 9 closed-unmerged human; 168 `fepitre-bot` excluded)
- Upstream repo: https://github.com/QubesOS/qubes-linux-kernel
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host-build,host-openqa}.yml`)
