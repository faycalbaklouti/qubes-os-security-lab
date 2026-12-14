# qubes-xscreensaver

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Shell |
| Test | none (`%define build_tests 0`) |
| Lint | none in CI (`sh -n xscreensaver-autostart`; `bash -n xscreensaver-newlogin-wrapper update-xscreensaver-hacks`; `shellcheck -x -e SC1117` on them) |
| Reuse | the upstream spec constructs (kept so the spec compares easily with Fedora's); C patches in upstream's GNU style |
| Fixtures | none |

## 1. What it is

`qubes-xscreensaver` packages upstream `xscreensaver` (currently `6.12`) for Qubes OS dom0 and GUI VMs (`sys-gui`, commit `c411d08`) using a Fedora-derived RPM spec (`xscreensaver.spec.in`, 1,249 lines), Qubes branding assets (`qubes-logo-{50,180,360}.{gif,xpm}`), a curated Fedora + Qubes patch series (`Qubes-0001..0009-*.patch`, `0001/0002-*.patch`, `xscreensaver-*.patch`), and three small shell wrappers. Upstream source tarballs are fetched from `https://ftp.qubes-os.org/distfiles/` and verified against `xscreensaver-@VERSION@.tar.gz.sha512` (`.qubesbuilder:9-12`, `Makefile:1-24`).

## 2. Code style

- **Languages and layout:** RPM spec (`xscreensaver.spec.in`, Fedora `mtasaka` style with `git`-managed `%prep` patch commits at lines 485-559), 15 unified patch files (`git format-patch` format for Qubes/DPMS patches), XPM/GIF branding assets, and three shell scripts:
  - `xscreensaver-autostart` (9 lines, POSIX `#!/bin/sh`, max 55 cols).
  - `xscreensaver-newlogin-wrapper` (28 lines, `#!/usr/bin/bash`, hard tabs, 2 lines > 80, max 138).
  - `update-xscreensaver-hacks` (92 lines, `#!/bin/bash`, hard tabs, max 74 cols).
- **Patches (`xscreensaver.spec.in:100-141`):** Follow upstream xscreensaver GNU-style C indentation inside C patches (2-space indent, space before `(`, braces indented 2 spaces, e.g. `Qubes-0001-Brand-with-Qubes.patch:14-29`). Number patches in their existing bands: `Patch6..10` for Qubes branding/UI (`Qubes-0001..0009-*.patch`), `Patch14001..14003` for Qubes DPMS/blanking fixes, and Fedora patches in their upstream numbering. Keep release-specific branding isolated in `Qubes-0009-Update-to-4-3-branding.patch` (`3fd612a`).
- **XPM assets:** Upstream xscreensaver's `minixpm.c` only supports 1 byte per pixel; regenerated XPM logos (`qubes-logo-360.xpm`) must stay within 1-byte-per-pixel color counts (`d127e67`).
- **Security and packaging hygiene:** Preserve non-SUID permissions on docs/man pages (`127928f`: `xscreensaver-auth` man page must not inherit SUID), keep `grabDesktopImages=False` and `lock=True` in `XScreenSaver.ad.in` (`xscreensaver.spec.in:513-518`), and keep `webcollage` offline (`Patch21`).

## 3. Tests and CI

- **CI (`.gitlab-ci.yml:1-7`):** Includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, and `/r4.3/gitlab-vm.yml` from `QubesOS/qubes-continuous-integration` (host and VM RPM builds, install, repro; no lint or test jobs).
- **Tests:** `%define build_tests 0` (`xscreensaver.spec.in:57`); no unit test suite in this repo.
- **Local checks before submitting:**
  ```sh
  sh -n xscreensaver-autostart
  bash -n xscreensaver-newlogin-wrapper update-xscreensaver-hacks
  shellcheck -x -e SC1117 xscreensaver-autostart xscreensaver-newlogin-wrapper update-xscreensaver-hacks
  ```
- Build the RPM via `qubes-builderv2` (or `rpmbuild`) for Fedora dom0 and VM, and test live screen blanking/locking/DPMS and branding visually on a real Qubes OS 4.3 display (`qubes-code-quality` C4.4).

## 4. Packaging

- RPM-only for both `host` and `vm` (`.qubesbuilder:1-12`, `xscreensaver.spec.in`, `Epoch: 2`, `version` = `6.12`, `rel` = `1`).
- `xscreensaver.spec.in:15` maps `@REL@` to `fedora_rel`, and `version` feeds `@VERSION@`; `@CHANGELOG@` is appended at line 1249. Upstream tarball integrity is verified by `xscreensaver-@VERSION@.tar.gz.sha512` (note `Makefile:17` has a typo in its error string printing "SHA256" while running `sha512sum`).
- Marek Marczykowski-Górecki handles all upstream version upgrades (`Update to 6.12`) and `version X.Y-R` release bumps. Regular PRs must not bump `version` or `rel`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `main` (`n = 9`, 0 bot commits; Marek Marczykowski-Górecki 7, Ali Mirjamali 1, Rusty Bird 1):

- **Subject length:** median 16 chars, p90 40.4, range 14-46 (100% <= 50 chars).
- **Prefix and case:** 0% prefixed in the 2024+ window (older commits occasionally use `ci:`, `spec:`); 77.8% start uppercase; 0% trailing period.
- **Body and trailers:** 77.8% (7/9) have bodies (median 1 line); 3 reference `QubesOS/qubes-issues#` (`Fixes QubesOS/qubes-issues#9937`, `QubesOS/qubes-issues#10102`, `QubesOS/qubes-issues#9317`); 0 `Signed-off-by:`; 0 fixups/reverts; median 1 file per commit (p90 7.6).

## 6. PR descriptions

From the PR export (19 PRs total; 16 merged human PRs, 3 closed-unmerged, 0 excluded):

- **Length and structure:** Brief plain prose: **median 12.0 visible words, p75 19.2, range 0-44** (2 empty bodies). Zero headings, bullets, code blocks, or `<details>` folds. Half (8/16) reference `QubesOS/qubes-issues#N`.
- **Real merged examples:**
  - https://github.com/QubesOS/qubes-xscreensaver/pull/12 (44 words): `"The patch removing online links was buggy and missed few places."` (3 sentences + `Fixes QubesOS/qubes-issues#8266`).
  - https://github.com/QubesOS/qubes-xscreensaver/pull/17 (18 words): `"xscreen saver code only supports byte per pixel:"` + upstream `minixpm.c` line link + `resolves:` issue URL.
  - https://github.com/QubesOS/qubes-xscreensaver/pull/16 (4 words): `"Fixes QubesOS/qubes-issues#9937"`.
- **Closed-unmerged PRs (3):** https://github.com/QubesOS/qubes-xscreensaver/pull/5, #6, and #7 were superseded by #8 or targeted an older release branch (`release4.0`) instead of the default branch.

## 7. What reviewers ask for

Reviews are handled by `marmarek` (`MEMBER`):

- **Preserve upstream Fedora spec constructs for diffability:** On https://github.com/QubesOS/qubes-xscreensaver/pull/12, `marmarek` rejected a spec style nit (`"Nit: useless use of cat"`): `"I'm (intentionally) keeping construct used in upstream spec, it makes it easier to compare."`
- **Target default branch and note backports:** On https://github.com/QubesOS/qubes-xscreensaver/pull/2: `"Just master, optionally giving hint in PR description to where it should be backported."`
- **Test builds, patches, and tarball hashes before opening a PR:** On https://github.com/QubesOS/qubes-xscreensaver/pull/2: `"For the next time, please test before opening PR."` and `"This require also updating source tarball hash."`
- **No screen-blanking regressions:** Major version bumps are held until blanking/DPMS regressions are resolved (#5).

## 8. Avoid

- Editing `xscreensaver.spec.in` away from Fedora's spec structure unnecessarily (Marek syncs fixes directly from Fedora `rpms/xscreensaver`, e.g. `60005aa`).
- Sending upstream xscreensaver core bugs here instead of upstream when they are not Qubes/Fedora packaging or DPMS/lockscreen integration issues.
- Generating 2-byte-per-pixel XPM logos (`d127e67`), accidentally making man pages SUID (`127928f`), or bumping `version`/`rel` in bug-fix PRs.

## 9. Sources

- Repository commit read: `QubesOS/qubes-xscreensaver` `main` at `e34e81348e` (2025-08-01).
- Computed data: `data/git_commits.json`, `data/code_metrics.json`, , PR dataset  (19 PRs, complete).
- Links: https://github.com/QubesOS/qubes-xscreensaver
