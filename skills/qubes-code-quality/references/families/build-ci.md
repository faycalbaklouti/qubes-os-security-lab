# Family: build-ci

Build, CI and test infrastructure family: what holds, what differs.

Covers 18 repositories: qubes-builderv2, qubes-builderv2-github, qubes-builder, qubes-builder-rpm, qubes-builder-debian, qubes-builder-archlinux, qubes-linux-template-builder, qubes-template-configs, qubes-template-whonix, qubes-template-kicksecure, qubes-gentoo, qubes-rpm, qubes-release-configs, qubes-infrastructure, qubes-infrastructure-mirrors, qubes-continuous-integration, openqa-tests-qubesos, tests-hw-setup. Per-repository guides are in `repos/`, the shared template-script guide in [the template-content notes](../families/build-ci.md#template-content), numbers in the study data.

Method: anonymous clones of each default branch (and the active branch where the default is stale) on 2026-12-14; `git log --since=2024-12-14 --no-merges` (1,043 commits after excluding bots, our account, the AI account `hippalectryon`, an `anon` identity and a `you@example.com` placeholder), with the last 150 commits added where a repository had fewer than 30 recent ones; the orchestrator's PR dataset (up to 200 PRs per repository, 992 PRs, 840 merged by maintainers and regular contributors). Visible words are counted the way `qubes-description-quality` D6 counts them (folds, code blocks and URLs removed).

| Repository | Test | Guide |
|---|---|---|
| openqa-tests-qubesos | the affected openQA job (an `openQArun` comment on the PR, or a private openQA instance) | [repos/openqa-tests-qubesos.md](../repos/openqa-tests-qubesos.md) |
| qubes-builder | retired: the legacy builder is no longer used | [repos/qubes-builder.md](../repos/qubes-builder.md) |
| qubes-builder-archlinux | `./qb -c builder-archlinux -t archlinux template all` (template build), then boot the template | [repos/qubes-builder-archlinux.md](../repos/qubes-builder-archlinux.md) |
| qubes-builder-debian | a builderv2 template build (`./qb -c builder-debian -t debian-13-xfce template all`), then boot the template | [repos/qubes-builder-debian.md](../repos/qubes-builder-debian.md) |
| qubes-builder-rpm | `./qb -c builder-rpm -t fedora-44-xfce template all`, then boot the template | [repos/qubes-builder-rpm.md](../repos/qubes-builder-rpm.md) |
| qubes-builderv2 | `./run-tests.sh tests/test_functions.py` (pytest-3 with CI's flags); a new module goes into a job's `PYTEST_TARGETS` | [repos/qubes-builderv2.md](../repos/qubes-builderv2.md) |
| qubes-builderv2-github | `./run-tests.sh "tests/test_command.py"` | [repos/qubes-builderv2-github.md](../repos/qubes-builderv2-github.md) |
| qubes-continuous-integration | run a component pipeline with `CI_BRANCH_REF` set to the branch (maintainer-run repository) | [repos/qubes-continuous-integration.md](../repos/qubes-continuous-integration.md) |
| qubes-gentoo | build and run the package in a Gentoo template (no CI) | [repos/qubes-gentoo.md](../repos/qubes-gentoo.md) |
| qubes-infrastructure | the README's `qubesctl` steps on a disposable test system (maintainer-run repository) | [repos/qubes-infrastructure.md](../repos/qubes-infrastructure.md) |
| qubes-infrastructure-mirrors | run `mkmetalink` or the checker against a real repository directory | [repos/qubes-infrastructure-mirrors.md](../repos/qubes-infrastructure-mirrors.md) |
| qubes-linux-template-builder | retired: no current release uses it | [repos/qubes-linux-template-builder.md](../repos/qubes-linux-template-builder.md) |
| qubes-release-configs | `./qb --builder-conf R4.3/qubes-os-r4.3-templates-itl.yml config get-templates` (maintainer-run repository) | [repos/qubes-release-configs.md](../repos/qubes-release-configs.md) |
| qubes-rpm | the `smoke-test` job on the `release4.x` branches (old releases only) | [repos/qubes-rpm.md](../repos/qubes-rpm.md) |
| qubes-template-configs | retired (builder v1) | [repos/qubes-template-configs.md](../repos/qubes-template-configs.md) |
| qubes-template-kicksecure | none here; builderv2's template job builds `kicksecure-18`, and changes go to Kicksecure/qubes-template-kicksecure (branch `trixie`) | [repos/qubes-template-kicksecure.md](../repos/qubes-template-kicksecure.md) |
| qubes-template-whonix | none here; builderv2's template jobs build the Whonix templates from Whonix/qubes-template-whonix (branch `trixie`) | [repos/qubes-template-whonix.md](../repos/qubes-template-whonix.md) |
| tests-hw-setup | applied to the test lab with salt-ssh (maintainer-run repository) | [repos/tests-hw-setup.md](../repos/tests-hw-setup.md) |

## 1. What holds across the family

- **One person decides.** marmarek merged every merged PR in 16 of the 17 repositories that have PRs (fepitre merges qubes-gentoo; the QubesOS Kicksecure fork has none, and Whonix and Kicksecure merge in their own repositories) and gives most reviews (65 of 112 in openqa-tests-qubesos, 144 of 231 in qubes-builderv2, 124 of 156 in qubes-builder-rpm, 68 of 82 in qubes-builder-debian). He runs the change before merging: openQA jobs, template builds, the builder itself.
- **Descriptions are short.** Merged human PRs have a median of 5 visible words (p75 22, p90 49, n = 840); maintainers 3, outside contributors 18.5 (p75 41, p90 91, n = 152). 33% are empty, 0.4% use headings, none uses `<details>` (the study data). For a one-commit PR the commit message is the description.
- **Commit messages explain why, briefly.** Subjects have a median of 24-49 characters per repository, imperative, no final period (0-9%). Bodies, when present, are 1-4 lines wrapped at 72 that give the reason ("It's EOL.", "Needed to upload packages."). Maintainers also push terse one-liners straight to `main` ("Fix yaml syntax", "Try again" in qubes-continuous-integration); those are not a model for a PR.
- **Issue references are plain lines.** In the 1,043 recent commits: 145 bare `QubesOS/qubes-issues#N` lines, 30 `Fixes`/`Closes QubesOS/qubes-issues#N` (or full URL), 1 `Fixes:` with a colon, and 10 `Fixes: <sha> "<subject>"` lines for follow-ups to an earlier commit (the study data). The form is functional, see correction B1.
- **Signed history in everything the builder fetches**: 99.7-100% of commits and merges in builderv2, builderv2-github, builder-*, release-configs, infrastructure, CI. Not in openqa-tests-qubesos (15% of commits, no merges) or tests-hw-setup (1%).
- **Versions belong to maintainers.** All 67 `version X.Y.Z` commits in qubes-infrastructure are marmarek's; qubes-rpm and qubes-linux-template-builder the same; Gentoo bumps come from fepitre's tool (qubes-gentoo PR #22). PRs never bump.
- **The owning layer wins.** Across the family reviewers move fixes to where they belong: services and dependencies into packages (builder-debian #12, #32, #36, #82; builder-rpm #12, #137; builder-archlinux #14, #56), test setup into `extra-files/system-tests/dom0.sls` (openqa #22), generic plugins free of distribution special cases (builderv2 #233), Whonix changes into Whonix's repository (template-whonix #9).
- **Existing users and older releases keep working.** Configs (builderv2 #136), `qb` behaviour (#173), dependencies on bookworm (#216), R4.0/R4.1 test paths (openqa #8, #18), stored past jobs (openqa #38), Ubuntu sharing Debian scripts (builder-debian #28).

## 2. Where the repositories differ

| Repository | State | CI checks | Tests | Commit subjects | PR words (median, outside contributors) |
|---|---|---|---|---|---|
| qubes-builderv2 | active | black -l80, mypy (fedora:40), shellcheck (grep), pytest jobs, Codecov | pytest in `tests/` | 64% `component:` (lowercase after) | 22 |
| qubes-builderv2-github | active, maintainers only | black, mypy, pytest (manual except `test` branch) | pytest | 31% prefixed | none (all maintainer) |
| openqa-tests-qubesos | active | none | the openQA run itself | 8% prefixed, capitalized | 23 |
| qubes-builder-rpm | template scripts active, rest legacy | template builds, shellcheck (grep, no `-x`) | build + boot template | 26% prefixed | 15 |
| qubes-builder-debian | same | template builds (incl. whonix-gateway) | same | 47% prefixed | 12 |
| qubes-builder-archlinux | same, community-driven | template build | same | 18-44% prefixed | 17 |
| qubes-release-configs | active, maintainers only | none | `qb config get-*` | 79% `R4.3:`/`devel:` | 13 (one PR) |
| qubes-continuous-integration | active, maintainers only | none (manual openQA pipeline) | component pipeline with `CI_BRANCH_REF` | 31% `R4.3:`/`devel:`/tool | 16 (one PR) |
| qubes-infrastructure | active, maintainers only | dom0 RPM build | Salt on a test system | 10% prefixed, short | 69 (two PRs) |
| qubes-infrastructure-mirrors | quiet | black + pylint, build | none | plain | 21 (one PR) |
| tests-hw-setup | one maintainer's lab | none | on the hardware | 14% prefixed, unsigned | none |
| qubes-gentoo | release branches, slow review | none | emerge in a Gentoo template | 95% `category/package:` | 26 |
| qubes-rpm | dormant since 2024 | r4.0/r4.1 build | smoke test, package matrix | plain | none |
| qubes-template-whonix, -kicksecure | QubesOS copies; builds use Whonix/Kicksecure repos | none | none | Patrick's short lowercase | none |
| qubes-builder, qubes-linux-template-builder, qubes-template-configs | retired (builder v1) | r4.1 leftovers | none | plain | 13.5-17.5 (none for template-configs) |

## 3. What our own submissions in this family show

Six of our PRs are open here (opened 2026-12-09 to 2026-12-12), none with a reply yet: qubes-builderv2 #272, #273, #274, qubes-builder-rpm #161, qubes-builder-archlinux #83, qubes-gentoo #41. Each body is about 4 KB with 244-613 visible words, 3-7 times the outside contributors' p90 of 91, in repositories where a third of merged PRs have no body at all. The per-repository guides list the norms to meet when these PRs are revised.

<a id="template-content"></a>

## 4. Template content

Applies to qubes-builder-rpm (`template_rpm/`), qubes-builder-debian (`template_debian/`, `template_ubuntu/`), qubes-builder-archlinux (`template_archlinux/`), qubes-template-whonix and qubes-template-kicksecure. Each per-repo guide in `repos/` adds that repository's own numbers and threads. Read at builder-rpm `0839bbf`, builder-debian `4560d9d`, builder-archlinux `02f6d3b` (all 2026-11-19), template-kicksecure `eb78da5`, template-whonix `origin/trixie` `c081c27`, builderv2 `12fc331`.

### 1 What it is

These repositories hold the shell scripts and package lists that builderv2's template plugin runs in a chroot to build template RPMs. builderv2 points at them directly: `builder-rpm/template_rpm` (`qubesbuilder/plugins/template/__init__.py:288`), `builder-archlinux/template_archlinux` (line 432), and the Whonix and Kicksecure flavor overlays (lines 334-377), passed as `TEMPLATE_CONTENT_DIR` and `TEMPLATE_FLAVOR_DIR`. Everything else in the builder-* repositories (`Makefile*.builder`, `Makefile.rpmbuilder`, `scripts/`, `prepare-chroot-*`, `mock/`, `pbuilder*`) is the package-build plugin of the legacy builder v1, which is no longer supported: marmarek, reviewing the README PR in builder-debian, said "the package builder plugin is obsolete, but template building part is still used in qubes-builderv2" (https://github.com/QubesOS/qubes-builder-debian/pull/100).

### 2 Code style

- Stage scripts run in order: `00_prepare.sh`, `01_install_core.sh`, `02_install_groups.sh` (plus `02_install_groups_<codename>.sh`), `04_install_qubes.sh`, `09_cleanup.sh`. Copy the header of the sibling script you are next to. Debian scripts start with `#!/bin/bash -e` and `# vim: set ts=4 sw=4 sts=4 et :`, turn on `set -x` when `DEBUG` is 1, and source `vars.sh` and `distribution.sh` from `${TEMPLATE_CONTENT_DIR}` with `# shellcheck source=` directives (`template_debian/02_install_groups.sh:1-12`). RPM scripts carry the GPL header and SPDX line before sourcing `distribution.sh` (`template_rpm/04_install_qubes.sh:1-26`); Arch scripts use `VERBOSE`/`DEBUG` for `set -x` (`template_archlinux/04_install_qubes.sh:1-9`). Indentation is 4 spaces.
- Commands inside the template go through the helpers, never a bare `chroot`: `chroot_cmd` (builderv2 `qubesbuilder/plugins/template/scripts/functions.sh`), `prepareChroot`, `aptInstall`, `installPackages`, `umount_all` (`template_debian/distribution.sh:51,140,206,223`). Flavor and option hooks run through `buildStep "${0}" "pre"` and `"post"` (`template_debian/02_install_groups.sh:28`); overlay repositories add `<flavor>/04_install_qubes_post.sh` and `09_cleanup_post.sh`.
- Legacy builder paths stay behind `if [ "0${IS_LEGACY_BUILDER}" -eq 1 ]` (`template_rpm/04_install_qubes.sh:33`, `template_archlinux/04_install_qubes.sh:17`). Don't delete them in passing.
- Package lists are named `packages[_<dist-or-codename>][_<flavor>].list` and `packages_qubes[_<flavor>].list`; the lookup order is in builderv2 `functions.sh:381-421`. Menu entries live in `appmenus_<codename>_<flavor>/{whitelisted,vm-whitelisted,netvm-whitelisted}-appmenus.list`, looked up in the order given in https://github.com/QubesOS/qubes-builderv2/pull/161.
- Ubuntu reuses the Debian scripts through symlinks (`template_ubuntu/00_prepare.sh`, `02_install_groups.sh`, `packages_qubes.list`). A change in `template_debian/` must keep working for Ubuntu, branching on `$DISTRIBUTION` if needed: "This is wrong, as this is script is used for Debian build" (marmarek, https://github.com/QubesOS/qubes-builder-debian/pull/28).
- Third-party repositories and keys are pinned in the repository (`template_rpm/3rd_party_software/RPM-GPG-KEY-rpmfusion-*`, `keys/`). APT sources use `signed-by=` instead of the global keyring, and weak keys are refused: marmarek, on an RSA1024 key, "we definitely don't want to trust such weak key in the default build" (https://github.com/QubesOS/qubes-builder-debian/pull/69).
- Behaviour that also matters for upgraded templates belongs in packages, not in build scripts. Services are enabled or disabled with the preset file in qubes-core-agent-linux (`vm-systemd/75-qubes-vm.preset`), not `systemctl mask` or deleting symlinks (builder-debian PRs #12, #36). Package dependencies go on the package that needs them (ben-grande on https://github.com/QubesOS/qubes-builder-debian/pull/82), and network fixes go into core-agent-linux (marmarek on builder-debian PR #32).
- Minimal templates stay small; check what a package pulls in before swapping or adding it (builder-debian PR #84, xterm kept because a terminal must remain and it is small).

### 3 Tests and CI

CI builds templates from these scripts with the shared jobs (`r4.3/` and `devel/gitlab-vm-<distro>-build-template.yml`; builder-debian also builds `whonix-gateway-18` by passing `qb_opts: "-c template-whonix"`). builder-rpm adds `checks:shellcheck` (`shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`); the others have no lint job, but scripts carry `# shellcheck` directives (66 in builder-debian), so keep them shellcheck-clean.

Locally, build the template from a builderv2 checkout with your branch as the component source. builderv2's README explains how: set `url` and `branch` on the component, add your key to `maintainers`, and use `verification-mode: less-secure-signed-commits-sufficient` (or `insecure-skip-checking` for your own branch only, `README.md:582`, `README.md:757`). Then:

    ./qb -c builder-debian -t debian-13-minimal template all
    ./run-tests.sh template debian-13-minimal          # same, as the CI job runs it

Template builds work best with the Qubes executor (a disposable). For behaviour, maintainers run openQA on the built template (`FLAVOR=templates`, `UPDATE_TEMPLATES`, `TEST_TEMPLATES`; openqa-tests-qubesos `README:19`). A PR that changes packages or menus should say which template and flavor were built and booted.

### 4 Packaging

These repositories ship no package of their own: the builder configs set `packages: False` for them (`example-configs/qubes-os-r4.3.yml`, entries `builder-rpm`, `builder-debian`, `template-whonix`). Template version and changelog come from builderv2's template plugin and the release configs; there is nothing to bump in a PR.

### 5-6 Commits and PR descriptions

Per repository (see the per-repo guides). Common to all: imperative subjects around 40 characters, an optional `template:` or `ci:` prefix, a body that says why when the change isn't obvious, and a bare `QubesOS/qubes-issues#N` line or `Fixes QubesOS/qubes-issues#N`. PR bodies are a few words to a few sentences.

### 7 What reviewers ask for (all five repositories)

- **The owning layer.** Services through presets, dependencies on the package, networking in core-agent-linux (builder-debian #12, #32, #36, #82).
- **Every distribution and flavor that shares the code.** Debian and Ubuntu share scripts (#28); minimal versus default flavors resolve different lists (builder-debian #73: "builderv2 minimal build includes non-minimal `packages_qubes.list`").
- **Deliberate defaults stay.** "Yes, kernel packages are installed on purpose." (https://github.com/QubesOS/qubes-builder-debian/pull/40).
- **Key hygiene.** `signed-by`, no weak keys, verifiable sources ("Where this key can be verified?", https://github.com/QubesOS/qubes-builder-debian/pull/6).
- **A build that works.** Reviewers paste the failing build log ("Template fails to build now", https://github.com/QubesOS/qubes-builder-debian/pull/85).

### 8 Avoid

- Editing the legacy `Makefile*`/`scripts/` plugin for builder v1, unless a maintainer asks.
- `systemctl mask`, removed symlinks or hand-edited config in a stage script for something an upgraded template also needs.
- A `template_debian/` change that breaks the Ubuntu symlinks, or a list change tested on one flavor only.
- Trusting a new APT or RPM key without `signed-by` or without saying where it can be verified.
- For Whonix and Kicksecure: sending the change to the QubesOS copy. The builder fetches `https://github.com/Whonix/qubes-template-whonix` and `https://github.com/Kicksecure/qubes-template-kicksecure`, branch `trixie`, verified against Patrick Schleizer's key (`example-configs/qubes-os-r4.3.yml:55-60`, `example-configs/kicksecure.yml:33-39`).

### 9 Sources

- Code: the files cited above at the commits listed at the top; builderv2 `qubesbuilder/plugins/template/__init__.py`, `qubesbuilder/plugins/template/scripts/functions.sh`, `example-configs/qubes-os-r4.3.yml`, `example-configs/kicksecure.yml`, `README.md`.
- Threads: https://github.com/QubesOS/qubes-builder-debian/pull/N for N = 6, 12, 28, 32, 36, 40, 69, 73, 82, 84, 85, 100; https://github.com/QubesOS/qubes-builderv2/pull/161.
