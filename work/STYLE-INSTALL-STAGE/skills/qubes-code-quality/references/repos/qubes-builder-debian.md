# qubes-builder-debian

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | a builderv2 template build (`./qb -c builder-debian -t debian-13-xfce template all`), then boot the template |
| Lint | none in CI |
| Reuse | `template_debian/distribution.sh`: `prepareChroot`, `aptInstall`, `installPackages`, `updateDebianSourceList`, `installQubesRepo`/`uninstallQubesRepo` |
| Fixtures | none: build and boot the template |

Read at `4560d9d` (main, 2026-11-19). Shared rules for the template scripts: [the template-content notes](../families/build-ci.md#template-content). Commits: 18 since 2024-12-14 (17 after excluding 1 by the AI account), so the last 150 commits (2019-02 to 2026-11) are also given. PRs: 100 (2015-07 to 2026-11), of which 83 merged PRs by maintainers and regular contributors.

## 1. What it is

The Debian and Ubuntu template content (`template_debian/`, `template_ubuntu/`) that builderv2 runs to build the debian-*, Whonix and Kicksecure base templates, plus the legacy builder v1 package plugin (`Makefile.debian`, `Makefile-pbuilder.debian`, `pbuilderrc`, `prepare-chroot-*`, `scripts/`), which is obsolete (marmarek on https://github.com/QubesOS/qubes-builder-debian/pull/100).

## 2. Code style

See the shared guide. Specific to this repository:
- `template_debian/distribution.sh` holds the helpers every stage script uses: `prepareChroot` (line 140), `aptInstall` (206), `installPackages` (223), `updateDebianSourceList` (296), `installQubesRepo`/`uninstallQubesRepo` (473, 510). Add to these instead of calling `apt-get` in a stage script.
- Per-release differences go into `02_install_groups_<codename>.sh` and `packages_<codename>[_minimal].list` (bookworm, trixie, forky, and the older ones still present), menu lists into `appmenus_<codename>_<flavor>/`.
- `template_ubuntu/` is mostly symlinks into `template_debian/` (`00_prepare.sh`, `02_install_groups.sh`, `packages_qubes.list`) plus Ubuntu's own `vars.sh` and package lists. Duplicating a whole script for Ubuntu was rejected in favour of a variable in `vars.sh` (https://github.com/QubesOS/qubes-builder-debian/pull/16).
- Scripts are bash with 4-space indentation (29 files; 2 still use tabs) and 66 `# shellcheck` directives (`template_debian/01_install_core.sh:9-11,27,50`).

## 3. Tests and CI

`.gitlab-ci.yml` includes the shared r4.3 and devel template-build jobs and adds `qb_opts: "-c template-whonix"` to the prepare jobs, so CI builds the debian-12/13 (default, minimal, xfce) and whonix-gateway-18 templates. There is no lint job here. Build locally from builderv2 as the shared guide describes (`./qb -c builder-debian -t debian-13-minimal template all`), and for package or menu changes also boot the template; reviewers paste build logs when a template breaks (https://github.com/QubesOS/qubes-builder-debian/pull/85).

## 4. Packaging

Nothing to package or bump (`packages: False` in builderv2's example config). Package dependencies of Qubes software belong in that software's package or in qubes-meta-packages, not in the template lists (ben-grande on https://github.com/QubesOS/qubes-builder-debian/pull/82).

## 5. Commits

| Measure | Since 2024-12-14 (17) | Last 150 (149) |
|---|---|---|
| Subject length, median / p90 | 40 / 51 | 39 / 56 |
| Prefixed `component: summary` | 47% (`ubuntu:`, `ci:`, `template:`) | 32% (`template:` 10, `ci:` 7, `ubuntu:` 4, `gitlab-ci:` 4) |
| Body present / median lines | 47% / 3 | 50% / 2 |
| qubes-issues reference | 29% (`Fixes QubesOS/qubes-issues#N` 12%) | 17% (7% `Fixes`) |
| Signed commits | 100% | 100% |
| Files / lines per commit, median | 1 / 10 | 1 / 8 |

Authors since 2024-12: marmarek 10, fepitre 4, then one commit each from three others. Merges by marmarek, `Merge remote-tracking branch 'origin/pr/N'`.

## 6. PR descriptions

Merged PRs (83): median 4 visible words, p75 14, p90 32; maintainers 4, other contributors 12. 29% are empty, none use headings or folds, 7% use bullets. 51% reference a qubes-issues ticket (23% with `Fixes`/`Closes`); 6% mention testing. Median 13 changed lines and one commit; median 2.7 days to merge.

Good examples:
- https://github.com/QubesOS/qubes-builder-debian/pull/72 (49 words): what `umount_all()` should clean up, why the check broke under builderv2, `Fixes QubesOS/qubes-issues#8316`.
- https://github.com/QubesOS/qubes-builder-debian/pull/76 (24 words): two concrete problems ibus causes, each with a link (issue, openQA step).
- https://github.com/QubesOS/qubes-builder-debian/pull/87 (39 words): the new template option, who needs it and why.

Closed without merge (13): the fix belonged in another component (#32 core-agent-linux, #82 the package itself), a whole script was duplicated for Ubuntu (#16, replaced by a reworked version that was merged), the tool was wrong (#36, `systemctl mask`), the packages were there on purpose (#40 kernels, #84 minimal template), the script is shared with Debian (#28), or the same change landed elsewhere (#48, #34).

## 7. What reviewers ask for

marmarek gives 68 of 82 reviews. Shared themes are in the shared guide; examples from this repository:
- **Put it in the component that owns it.** "the right place to do it is in" core-agent-linux's `qubes-fix-nm-conf.sh` (https://github.com/QubesOS/qubes-builder-debian/pull/32); presets instead of removing a unit symlink (#12).
- **Don't use tools meant for local administrators.** marmarek and adrelanos on `systemctl mask`: new and upgraded templates would differ (https://github.com/QubesOS/qubes-builder-debian/pull/36).
- **Mind template size.** "But xfce4-terminal has more dependencies, so it will make minimal template bigger..." (https://github.com/QubesOS/qubes-builder-debian/pull/84).
- **Check every flavor.** #73: the minimal option and the minimal flavor resolve different lists.
- **Keys you can trust.** `signed-by` and no RSA1024 (#69); where can this key be verified (#6).
- **Explain non-obvious shell.** "Please add some comment how this sed expression works." (https://github.com/QubesOS/qubes-builder-debian/pull/7).
- **Remove a package only with a correct reason.** On #77, the claim that `dbus-x11` is unused was wrong for qubes ("`dbus-x11` is how session dbus is started inside a VM").

## 8. Avoid

- Changes to the obsolete builder v1 parts (`Makefile*.debian`, `pbuilder*`, `prepare-chroot-*`).
- Editing a symlinked script for Ubuntu only, or a Debian-only change that breaks Ubuntu.
- Removing packages because "nothing depends on them" without checking minimal templates, sys-net use and `xdg-open` backends (#77, #84).
- `systemctl mask` or ad-hoc config edits for behaviour that upgraded templates also need.

## 9. Sources

- Code at `4560d9d`: `.gitlab-ci.yml`, `template_debian/{distribution.sh,01_install_core.sh,02_install_groups.sh}`, `template_ubuntu/`; builderv2 `example-configs/qubes-os-r4.3.yml`.
- Threads: https://github.com/QubesOS/qubes-builder-debian/pull/N for N = 6, 7, 12, 14, 16, 28, 32, 34, 36, 40, 48, 69, 72, 73, 76, 77, 82, 84, 85, 87, 100.
