# qubes-builder-rpm

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | `./qb -c builder-rpm -t fedora-44-xfce template all`, then boot the template |
| Lint | `shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))` |
| Reuse | `template_rpm/distribution.sh`: `prepareChroot`, `yumConfigRepository`, `yumInstall`, `yumGroupInstall`, `verifyPackages`, `installPackages` (never direct `dnf` calls) |
| Fixtures | none: build and boot the template |

Read at `0839bbf` (main, 2026-11-19). Shared rules for the template scripts: [the template-content notes](../families/build-ci.md#template-content). Commits: 32 since 2024-12-14 (31 after excluding 1 by the AI account). PRs: 163 (2016-03 to 2026-12), of which 142 merged PRs by maintainers and regular contributors.

## 1. What it is

The Fedora and CentOS Stream template content (`template_rpm/`) that builderv2 runs to build the fedora-* templates (`qubesbuilder/plugins/template/__init__.py:288` in builderv2), plus the legacy builder v1 RPM plugin (`Makefile*.rpmbuilder`, `mock/`, `dnf/`, `repos/`, `scripts/`), which is no longer supported (`README.md`; marmarek on https://github.com/QubesOS/qubes-builder-rpm/pull/159).

## 2. Code style

See the shared guide. Specific to this repository:
- `template_rpm/distribution.sh` holds the helpers: `prepareChroot` (line 88), `yumConfigRepository` (96), `yumInstall` (131), `yumGroupInstall` (163), `verifyPackages` (230), `installPackages` (255). Install through them, not with direct `dnf` calls.
- Stage scripts carry the GPL header with `SPDX-License-Identifier: GPL-2.0-or-later` and a `# shellcheck source=template_rpm/distribution.sh` directive (`template_rpm/04_install_qubes.sh:1-26`).
- Flavors are lists: `packages_fedora[_minimal|_xfce].list`, `packages_qubes[_minimal|_xfce].list`, `packages_centos-stream*.list`; menu entries in `appmenus_fedora[_<flavor>]/` and release-specific `appmenus_fc<NN>/` directories (reviewers asked for a release-specific directory for a Fedora 41 change, https://github.com/QubesOS/qubes-builder-rpm/pull/139). `comps-qubes-template.xml` defines the package groups.
- Third-party repositories are pinned in `template_rpm/3rd_party_software/` (rpmfusion release RPMs and `RPM-GPG-KEY-rpmfusion-*` per Fedora release). marmarek updates them for each Fedora release (`git log -- template_rpm/3rd_party_software`: "Add Fedora 45 keys", "Update rpmfusion to the final F45 version").
- Behaviour that differs per Qubes release is gated on `TEMPLATE_VERSION` (its first two numbers are the Qubes release): marmarek wants a feature "not included in R4.3 templates yet, only R4.4+" (https://github.com/QubesOS/qubes-builder-rpm/pull/152).

## 3. Tests and CI

`.gitlab-ci.yml` includes the shared r4.3 and devel Fedora template-build jobs and adds `checks:shellcheck`:

    shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))

(no `-x`, unlike the shared `.shellcheck` job). Build locally from builderv2 (`./qb -c builder-rpm -t fedora-44-xfce template all`, see the shared guide). For package, group or menu changes, boot the template and check the affected applications; reviewers link CI or build logs when a template breaks ("This reliably breaks building any non-minimal template (see CI)", https://github.com/QubesOS/qubes-builder-rpm/pull/137).

## 4. Packaging

Nothing to package or bump: builderv2 configs set `packages: False` for builder-rpm. Changes to files inside the built template that should also reach existing templates belong in a package, usually core-agent-linux (marmarek on #137: "modifications to the template's files should be done via some package").

## 5. Commits

| Measure | Value (31 commits since 2024-12-14) |
|---|---|
| Subject length, median / p90 | 37 / 49 characters |
| Prefixed `component: summary` | 26% (`template:` 4, `ci:` 3); most subjects are plain sentences ("Add Fedora 45 keys") |
| Body present | 84%, median 1.5 lines, wrapped at 72 |
| qubes-issues reference | 55% of commits; `Fixes QubesOS/qubes-issues#N` 13%, otherwise a bare `QubesOS/qubes-issues#N` line |
| Signed | 100% of commits and merges |
| Files / lines per commit, median | 2 / 7 |

Authors: marmarek 24, Yanase Yuki 6, Janik Besendorf 1. Merges by marmarek (`Merge remote-tracking branch 'origin/pr/N'`).

## 6. PR descriptions

Merged PRs (142): median 4.5 visible words, p75 27, p90 50; maintainers 4, other contributors 15. 30% are empty, no headings or folds, 2% bullets, 2% code blocks. 30% reference a qubes-issues ticket (9% with `Fixes`); 7% mention testing. Median 11 changed lines, one commit, 2.9 days to merge.

Good examples:
- https://github.com/QubesOS/qubes-builder-rpm/pull/143 (85 words): why an empty `history.sqlite` breaks dnf, with the error the user sees.
- https://github.com/QubesOS/qubes-builder-rpm/pull/148 (12 words, contributor): the change and the reason in two sentences.
- https://github.com/QubesOS/qubes-builder-rpm/pull/139 (13 words, contributor): which new application and which release.

Closed without merge (14): the maintainer did it another way (#131, replaced by the "fonts" group in #136), the cause was elsewhere (#133) or the fix was not needed (#129, the package was already in the build log), a dependency belonged in a package (#12), the change silently disabled a mechanism (#76), or old WIP (#7, #40, #63, #94, #106).

## 7. What reviewers ask for

marmarek gives 124 of 156 reviews; fepitre 24.
- **The description and commit message must match the change.** "The description doesn't match the implementation." (https://github.com/QubesOS/qubes-builder-rpm/pull/137); on #155, asking whether the commit message named the right group.
- **Template files through packages.** #137, and #12: "I'd rather include it as a dependency of appropriate package" (https://github.com/QubesOS/qubes-builder-rpm/pull/12).
- **Gate by Qubes release.** #152 (R4.4+ only, using `TEMPLATE_VERSION`), #139 (release-specific appmenus directory).
- **Follow upstream Fedora.** On #131 marmarek checked what Fedora Workstation installs and used the same group; on #155 he suggested the `firefox` group as Fedora does.
- **Don't break the other flavors.** #137 broke every non-minimal build; #76 changed a list name without changing where it is written.
- **Show the error.** "Can you paste exact error message?" (https://github.com/QubesOS/qubes-builder-rpm/pull/2).

## 8. Avoid

- Changes to the legacy builder v1 plugin (`Makefile*.rpmbuilder`, `mock/`, `scripts/generate-*`) unless a maintainer asks.
- Editing configuration inside the template in a stage script when a package should own it.
- New package sets for all releases at once when the feature is for the next release only.
- Commit messages or descriptions that name a different package, group or mechanism than the diff.

## 9. Sources

- Code at `0839bbf`: `.gitlab-ci.yml`, `README.md`, `template_rpm/{distribution.sh,04_install_qubes.sh}`, `template_rpm/3rd_party_software/`; builderv2 `qubesbuilder/plugins/template/__init__.py`.
- Threads: https://github.com/QubesOS/qubes-builder-rpm/pull/N for N = 2, 7, 12, 40, 63, 76, 94, 106, 129, 131, 133, 136, 137, 139, 143, 148, 152, 155, 159.
