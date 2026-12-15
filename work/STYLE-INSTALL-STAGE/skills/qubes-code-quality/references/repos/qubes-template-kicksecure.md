# qubes-template-kicksecure

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | none here; builderv2's template job builds `kicksecure-18`, and changes go to Kicksecure/qubes-template-kicksecure (branch `trixie`) |
| Lint | none in CI |
| Reuse | the shared template-content guide |
| Fixtures | none |

Read at `eb78da5` (master, 2025-09-27). Shared rules for template scripts: [the template-content notes](../families/build-ci.md#template-content). Commits: 11 since 2024-12-14, plus the last 150 (2016-04 to 2025-09) for habits. PRs: the dataset has none for this repository, which is a GitHub fork.

## 1. What it is

The Kicksecure flavor overlay for Qubes templates: `kicksecure/04_install_qubes_post.sh` and `09_cleanup_post.sh`, menu lists in `appmenus_trixie_kicksecure/`, the signing key `keys/kicksecure-developer-patrick.asc`, and builder v1 glue (`Makefile.builder`, `kicksecure.conf`). builderv2 adds it as a flavor directory for the `kicksecure` template flavor (builderv2 `qubesbuilder/plugins/template/__init__.py:363-377`).

**The builds use Kicksecure's own repository.** builderv2's Kicksecure config fetches `https://github.com/Kicksecure/qubes-template-kicksecure.git`, branch `trixie`, verified against Patrick Schleizer's key (builderv2 `example-configs/kicksecure.yml:33-39`); this QubesOS fork's default branch is `master`. Contributions go to the Kicksecure repository under its terms (`CONTRIBUTING.md`: GPLv3-or-later plus a relicensing grant to ENCRYPTED SUPPORT LP) and Kicksecure's policy on AI-assisted contributions.

## 2. Code style

See the shared guide. `kicksecure/04_install_qubes_post.sh:1-30` shows the expected header: `#!/bin/bash -e`, vim modeline, every copyright holder, GPL text and `SPDX-License-Identifier: GPL-3.0-or-later`, then `set -x` under `DEBUG`. `Makefile.builder` limits `APPMENUS_DIR` to Kicksecure builds with `ifneq (,$(findstring kicksecure, $(TEMPLATE_FLAVOR)))` and exports extra variables through `TEMPLATE_ENV_WHITELIST`.

## 3. Tests and CI

No CI in this repository. builderv2 builds `kicksecure-18` in its template jobs (`.gitlab-ci.yml:656`), and openQA tests the template when it is published to testing.

## 4. Packaging

None; the overlay only feeds the template build.

## 5. Commits

| Measure | Since 2024-12-14 (11) | Last 150 |
|---|---|---|
| Subject length, median / p90 | 30 / 67 | 28 / 65 |
| Prefix | none | 3% |
| Body present | 0% | 24% |
| Authors | Aaron Rainbolt 8, Patrick Schleizer 3 | Patrick Schleizer 126, marmarek 11, Aaron Rainbolt 8, fepitre 5 |

All commits are signed; Patrick merges contributors' branches (`Merge remote-tracking branch '<contributor>/<branch>'`, 6 since 2024-12).

## 6. PR descriptions

No PRs in the dataset. Work arrives as merged branches from the Kicksecure developers.

## 7. What reviewers ask for

No review data. Kicksecure changes are reviewed in the Kicksecure project, not here.

## 8. Avoid

- Opening PRs on this fork. Use Kicksecure/qubes-template-kicksecure (branch `trixie`), after reading Kicksecure's contribution and AI policies.

## 9. Sources

- Code at `eb78da5`: `CONTRIBUTING.md`, `Makefile.builder`, `kicksecure.conf`, `kicksecure/04_install_qubes_post.sh`; builderv2 `example-configs/kicksecure.yml`, `qubesbuilder/plugins/template/__init__.py`, `.gitlab-ci.yml`.
