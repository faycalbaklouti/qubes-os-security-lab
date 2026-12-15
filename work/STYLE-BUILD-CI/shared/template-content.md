# Shared guide: template content repositories

Applies to qubes-builder-rpm (`template_rpm/`), qubes-builder-debian (`template_debian/`, `template_ubuntu/`), qubes-builder-archlinux (`template_archlinux/`), qubes-template-whonix and qubes-template-kicksecure. Each per-repo guide in `repos/` adds that repository's own numbers and threads. Read at builder-rpm `0839bbf`, builder-debian `4560d9d`, builder-archlinux `02f6d3b` (all 2026-11-19), template-kicksecure `eb78da5`, template-whonix `origin/trixie` `c081c27`, builderv2 `12fc331`.

## 1 What it is

These repositories hold the shell scripts and package lists that builderv2's template plugin runs in a chroot to build template RPMs. builderv2 points at them directly: `builder-rpm/template_rpm` (`qubesbuilder/plugins/template/__init__.py:288`), `builder-archlinux/template_archlinux` (line 432), and the Whonix and Kicksecure flavor overlays (lines 334-377), passed as `TEMPLATE_CONTENT_DIR` and `TEMPLATE_FLAVOR_DIR`. Everything else in the builder-* repositories (`Makefile*.builder`, `Makefile.rpmbuilder`, `scripts/`, `prepare-chroot-*`, `mock/`, `pbuilder*`) is the package-build plugin of the legacy builder v1, which is no longer supported: marmarek, reviewing the README PR in builder-debian, said "the package builder plugin is obsolete, but template building part is still used in qubes-builderv2" (https://github.com/QubesOS/qubes-builder-debian/pull/100).

## 2 Code style

- Stage scripts run in order: `00_prepare.sh`, `01_install_core.sh`, `02_install_groups.sh` (plus `02_install_groups_<codename>.sh`), `04_install_qubes.sh`, `09_cleanup.sh`. Copy the header of the sibling script you are next to. Debian scripts start with `#!/bin/bash -e` and `# vim: set ts=4 sw=4 sts=4 et :`, turn on `set -x` when `DEBUG` is 1, and source `vars.sh` and `distribution.sh` from `${TEMPLATE_CONTENT_DIR}` with `# shellcheck source=` directives (`template_debian/02_install_groups.sh:1-12`). RPM scripts carry the GPL header and SPDX line before sourcing `distribution.sh` (`template_rpm/04_install_qubes.sh:1-26`); Arch scripts use `VERBOSE`/`DEBUG` for `set -x` (`template_archlinux/04_install_qubes.sh:1-9`). Indentation is 4 spaces.
- Commands inside the template go through the helpers, never a bare `chroot`: `chroot_cmd` (builderv2 `qubesbuilder/plugins/template/scripts/functions.sh`), `prepareChroot`, `aptInstall`, `installPackages`, `umount_all` (`template_debian/distribution.sh:51,140,206,223`). Flavor and option hooks run through `buildStep "${0}" "pre"` and `"post"` (`template_debian/02_install_groups.sh:28`); overlay repositories add `<flavor>/04_install_qubes_post.sh` and `09_cleanup_post.sh`.
- Legacy builder paths stay behind `if [ "0${IS_LEGACY_BUILDER}" -eq 1 ]` (`template_rpm/04_install_qubes.sh:33`, `template_archlinux/04_install_qubes.sh:17`). Don't delete them in passing.
- Package lists are named `packages[_<dist-or-codename>][_<flavor>].list` and `packages_qubes[_<flavor>].list`; the lookup order is in builderv2 `functions.sh:381-421`. Menu entries live in `appmenus_<codename>_<flavor>/{whitelisted,vm-whitelisted,netvm-whitelisted}-appmenus.list`, looked up in the order given in https://github.com/QubesOS/qubes-builderv2/pull/161.
- Ubuntu reuses the Debian scripts through symlinks (`template_ubuntu/00_prepare.sh`, `02_install_groups.sh`, `packages_qubes.list`). A change in `template_debian/` must keep working for Ubuntu, branching on `$DISTRIBUTION` if needed: "This is wrong, as this is script is used for Debian build" (marmarek, https://github.com/QubesOS/qubes-builder-debian/pull/28).
- Third-party repositories and keys are pinned in the repository (`template_rpm/3rd_party_software/RPM-GPG-KEY-rpmfusion-*`, `keys/`). APT sources use `signed-by=` instead of the global keyring, and weak keys are refused: marmarek, on an RSA1024 key, "we definitely don't want to trust such weak key in the default build" (https://github.com/QubesOS/qubes-builder-debian/pull/69).
- Behaviour that also matters for upgraded templates belongs in packages, not in build scripts. Services are enabled or disabled with the preset file in qubes-core-agent-linux (`vm-systemd/75-qubes-vm.preset`), not `systemctl mask` or deleting symlinks (builder-debian PRs #12, #36). Package dependencies go on the package that needs them (ben-grande on https://github.com/QubesOS/qubes-builder-debian/pull/82), and network fixes go into core-agent-linux (marmarek on builder-debian PR #32).
- Minimal templates stay small; check what a package pulls in before swapping or adding it (builder-debian PR #84, xterm kept because a terminal must remain and it is small).

## 3 Tests and CI

CI builds templates from these scripts with the shared jobs (`r4.3/` and `devel/gitlab-vm-<distro>-build-template.yml`; builder-debian also builds `whonix-gateway-18` by passing `qb_opts: "-c template-whonix"`). builder-rpm adds `checks:shellcheck` (`shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`); the others have no lint job, but scripts carry `# shellcheck` directives (66 in builder-debian), so keep them shellcheck-clean.

Locally, build the template from a builderv2 checkout with your branch as the component source. builderv2's README explains how: set `url` and `branch` on the component, add your key to `maintainers`, and use `verification-mode: less-secure-signed-commits-sufficient` (or `insecure-skip-checking` for your own branch only, `README.md:582`, `README.md:757`). Then:

    ./qb -c builder-debian -t debian-13-minimal template all
    ./run-tests.sh template debian-13-minimal          # same, as the CI job runs it

Template builds work best with the Qubes executor (a disposable). For behaviour, maintainers run openQA on the built template (`FLAVOR=templates`, `UPDATE_TEMPLATES`, `TEST_TEMPLATES`; openqa-tests-qubesos `README:19`). A PR that changes packages or menus should say which template and flavor were built and booted.

## 4 Packaging

These repositories ship no package of their own: the builder configs set `packages: False` for them (`example-configs/qubes-os-r4.3.yml`, entries `builder-rpm`, `builder-debian`, `template-whonix`). Template version and changelog come from builderv2's template plugin and the release configs; there is nothing to bump in a PR.

## 5-6 Commits and PR descriptions

Per repository (see the per-repo guides). Common to all: imperative subjects around 40 characters, an optional `template:` or `ci:` prefix, a body that says why when the change isn't obvious, and a bare `QubesOS/qubes-issues#N` line or `Fixes QubesOS/qubes-issues#N`. PR bodies are a few words to a few sentences.

## 7 What reviewers ask for (all five repositories)

- **The owning layer.** Services through presets, dependencies on the package, networking in core-agent-linux (builder-debian #12, #32, #36, #82).
- **Every distribution and flavor that shares the code.** Debian and Ubuntu share scripts (#28); minimal versus default flavors resolve different lists (builder-debian #73: "builderv2 minimal build includes non-minimal `packages_qubes.list`").
- **Deliberate defaults stay.** "Yes, kernel packages are installed on purpose." (https://github.com/QubesOS/qubes-builder-debian/pull/40).
- **Key hygiene.** `signed-by`, no weak keys, verifiable sources ("Where this key can be verified?", https://github.com/QubesOS/qubes-builder-debian/pull/6).
- **A build that works.** Reviewers paste the failing build log ("Template fails to build now", https://github.com/QubesOS/qubes-builder-debian/pull/85).

## 8 Avoid

- Editing the legacy `Makefile*`/`scripts/` plugin for builder v1, unless a maintainer asks.
- `systemctl mask`, removed symlinks or hand-edited config in a stage script for something an upgraded template also needs.
- A `template_debian/` change that breaks the Ubuntu symlinks, or a list change tested on one flavor only.
- Trusting a new APT or RPM key without `signed-by` or without saying where it can be verified.
- For Whonix and Kicksecure: sending the change to the QubesOS copy. The builder fetches `https://github.com/Whonix/qubes-template-whonix` and `https://github.com/Kicksecure/qubes-template-kicksecure`, branch `trixie`, verified against Patrick Schleizer's key (`example-configs/qubes-os-r4.3.yml:55-60`, `example-configs/kicksecure.yml:33-39`).

## 9 Sources

- Code: the files cited above at the commits listed at the top; builderv2 `qubesbuilder/plugins/template/__init__.py`, `qubesbuilder/plugins/template/scripts/functions.sh`, `example-configs/qubes-os-r4.3.yml`, `example-configs/kicksecure.yml`, `README.md`.
- Threads: https://github.com/QubesOS/qubes-builder-debian/pull/N for N = 6, 12, 28, 32, 36, 40, 69, 73, 82, 84, 85, 100; https://github.com/QubesOS/qubes-builderv2/pull/161.
