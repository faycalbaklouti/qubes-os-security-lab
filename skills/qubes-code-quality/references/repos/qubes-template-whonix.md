# qubes-template-whonix

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | none here; builderv2's template jobs build the Whonix templates from Whonix/qubes-template-whonix (branch `trixie`) |
| Lint | none in CI |
| Reuse | the shared template-content guide |
| Fixtures | none |

Read at `origin/trixie` `c081c27` (2025-10-01); the default branch `master` (`d2d20ca`, 2023-07-09) is stale. Shared rules for template scripts: [the template-content notes](../families/build-ci.md#template-content). Commits: none on `master` since 2024-12-14, so the last 150 commits of `trixie` (2016-04 to 2025-09) are used. PRs: 13 (2015-04 to 2023-07), 12 merged, all but one by the Whonix maintainer.

## 1. What it is

The Whonix flavor overlay for Qubes templates: `whonix-gateway/` and `whonix-workstation/` hook scripts (`04_install_qubes_post.sh`, `09_cleanup_post.sh`), menu lists in `appmenus_trixie_whonix-*`, the signing key `keys/whonix-developer-patrick.asc`, and builder v1 glue (`Makefile.builder`, `whonix.conf`). builderv2 adds it as `TEMPLATE_FLAVOR_DIR` for the whonix-gateway and whonix-workstation flavors (builderv2 `qubesbuilder/plugins/template/__init__.py:334-361`).

**This QubesOS repository is not what the builds use.** builderv2 fetches `https://github.com/Whonix/qubes-template-whonix`, branch `trixie`, verified against Patrick Schleizer's key `916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA` (builderv2 `example-configs/qubes-os-r4.3.yml:55-60`). marmarek told the Whonix maintainer so directly: "You don't need to update this repo, templates are built directly from the Whonix one" (https://github.com/QubesOS/qubes-template-whonix/pull/9), and adrelanos wrote the same on #12. Changes go to Whonix's repository, under Whonix's contribution terms (`CONTRIBUTING.md`: GPLv3-or-later plus a relicensing grant to ENCRYPTED SUPPORT LP) and Whonix's policy on AI-assisted contributions.

## 2. Code style

See the shared guide. Hook scripts carry a GPL header with all copyright holders and `SPDX-License-Identifier: GPL-3.0-or-later`, start `#!/bin/bash -e` with the vim modeline, and run commands through `chroot_cmd` (the Kicksecure twin, `kicksecure/04_install_qubes_post.sh:1-30`, has the same shape). marmarek once caught `$chroot_cmd` used where `chroot_cmd` is a function (https://github.com/QubesOS/qubes-template-whonix/pull/6).

## 3. Tests and CI

No CI in this repository. Whonix templates are built by builderv2's template jobs from the Whonix repository (`qubes-template-whonix-gateway-18` and `-workstation-18` in builderv2's `.gitlab-ci.yml:649-652`; builder-debian's CI also builds `whonix-gateway-18`), and tested by openQA's `whonixcheck` and `whonix_firstrun` modules.

## 4. Packaging

None; builderv2 sets `packages: False` for `template-whonix`.

## 5. Commits

Last 150 commits on `trixie`: subjects median 29, p90 73 characters, mostly short lowercase phrases without a prefix (`readme`, `bookworm`); 25% have a body; 7% link a qubes-issues ticket, as a full URL. All signed. Authors: Patrick Schleizer 126, marmarek 11, Aaron Rainbolt 8, fepitre 5. Merges are Patrick's (`Merge remote-tracking branch '<contributor>/<branch>' into trixie`).

## 6. PR descriptions

13 PRs, 83% empty bodies, median 0 visible words. The PRs are mostly the Whonix maintainer syncing the QubesOS copy; the last was in 2023.

## 7. What reviewers ask for

marmarek's comments here are about where things live: build from the Whonix repository, add the release config elsewhere (#10, #11), and say in the README which location is canonical (#9).

## 8. Avoid

- Any PR to this QubesOS copy. Send Whonix template changes to Whonix/qubes-template-whonix (branch `trixie`) after reading Whonix's contribution and AI policies; Qubes-side behaviour belongs in builderv2's template plugin or qubes-core-admin-addon-whonix.

## 9. Sources

- Code at `c081c27` (`origin/trixie`) and `d2d20ca` (`master`): `CONTRIBUTING.md`, `README.md`, `whonix-gateway/`, `appmenus_trixie_whonix-*`; builderv2 `example-configs/qubes-os-r4.3.yml`, `qubesbuilder/plugins/template/__init__.py`, `.gitlab-ci.yml`.
- Threads: https://github.com/QubesOS/qubes-template-whonix/pull/6, /9, /10, /11, /12.
