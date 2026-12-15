# Desktop environment packages (shared guide)

Covers qubes-desktop-linux-xfce4, -xfce4-xfwm4, -kde, -i3, -i3-settings-qubes and -awesome. Each has a short file of its own facts; this file holds what they share. PR data: 198 PRs (2016-02 to 2026-12), of which 150 were merged PRs by maintainers and regular contributors. Commit numbers per repo are in their files (the window since 2024-12-14 holds 3-19 human commits per repo, so they also use five years).

## 1 What it is

Two kinds of package for the desktop that runs in dom0 or a GUI domain:
- **Upstream software plus Qubes patches**: xfwm4 (9 patches), i3 (1 patch), awesome (6 patches). The upstream tarball is fetched by version and checked against `<name>-<version>.tar.*.sha512`; the patches draw each window in its qube's colour and show the qube name.
- **Configuration packages**: xfce4 (`xfce4-settings-qubes`), kde (`kde-settings-qubes`), i3-settings (`i3-settings-qubes` plus `qubes-i3status`). They ship Qubes defaults and small helper scripts.

## 2 Code style

- **Patches** are `git format-patch` files named `NNNN-Subject-words.patch`, applied in order by the spec (`PatchN:` with `%autosetup -p1`, or `%patch -P N -p1` in awesome) and, for Debian, by `series-debian.conf` through `debian-quilt` (xfwm4, i3). A new patch takes the next number and goes into both lists. The C inside a patch follows the upstream project's style.
- **Upstream first** for patches: "Upstream first. When it get accepted, it will probably be worth backporting in our repo to older version." ([xfce4#28](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/28)). Link the upstream merge request in the PR ([xfwm4#23](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/23)).
- **Defaults reach fresh installs only.** Config files ship as `*.qubes` and are swapped in by an rpm `%settings_replace` macro in `%triggerin` (`xfce4-settings-qubes.spec.in:38-66`, `i3-settings-qubes.spec.in:44-46`, `kde-settings-qubes.spec.in:107-113`) and on Debian by `debian/displace` with the `.qubes` extension. Users' existing settings stay: "This doesn't really work for existing installs" ([kde#21](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/21)). xfce4 migrates existing users with numbered steps in `update-xfce-config` (lines 36-52); kde, i3 and awesome have no such mechanism, so say in the PR what existing users get.
- **A preference is not a default.** Changing a default needs a reason beyond taste; marmarek cited the FAQ entry on "make my preference the default" ([xfwm4#20](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20)) and closed a shadow tweak per an issue decision ([xfce4#25](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/25)).
- **Shell scripts** are POSIX `sh` or bash with `set -eu` (`update-xfce-config:1-3`, `qubes-i3-xdg-autostart:1-2`), 4-space indents, `local` in functions. No CI job runs shellcheck here; keep `shellcheck -x -e SC1117` (the shared template's arguments) clean anyway, and prefer shell builtins to piping into external tools ([i3-settings#25](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/25)).
- **Qubes queries** go through `qubesadmin`, not `qvm-*` subprocesses ("don't use subprocess for calling qvm-* tools - it's quite expensive", [i3-settings#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23)); use global properties (`default_audiovm`, `default-pool`) instead of hardcoded qube or pool names ([i3-settings#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23), [i3-settings#1](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/1)).
- Don't hook into other components' windows: "such monkey patching of qrexec prompt window is" not a good idea ([xfce4#34](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/34)).

## 3 Tests and CI

No unit tests or lint jobs in any of the six. CI is package build and install only, from the shared templates; which release each targets differs (xfce4 `devel`; xfwm4 and kde `r4.3`; i3 and i3-settings `r4.2` and `r4.3`; awesome `r4.2` only). Build breakages maintainers point out: a missing epoch ([awesome#17](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/17)), a misnamed hash file ([i3#49](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/49)), an automake mismatch ([i3#43](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/43)), a platform to drop or fix ([i3#40](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/40)).

Verification is manual: build the package with qubes-builderv2, install it in dom0 or a GUI domain of the target release, log in to that desktop and check the change, including on a profile that existed before the change. marmarek asks which releases a change was tested on ("Is it also relevant for (and tested on) R4.2?", [i3#54](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/54)).

## 4 Packaging

- `version` and `rel` files feed `@VERSION@`, `@REL@` and `@CHANGELOG@` in `*.spec.in`. marmarek bumps them in `version X` commits; PRs don't, except an upstream update in a wrapper repo, which changes `version`, resets `rel`, replaces the `.sha512` file, refreshes the patches and adjusts the spec (`db3d31a` in i3: "Update to upstream version 4.25.1").
- Where a repo keeps its own Debian changelog (`debian-pkg/debian/changelog` in i3 and xfwm4), new entries go on top ("Please add new changelog entry at the top, not replace it.", [i3#29](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/29)).
- Debian packaging: xfwm4 and i3 use `debian-pkg/debian` plus the quilt series; xfce4 and i3-settings use `debian/` with `displace`; kde and awesome build RPMs only (`.qubesbuilder`).
- `main` is the current release; backports to older release branches are the maintainers' call.

## 5 Commits

Capitalized imperative subjects without prefix dominate ("Disable automatic session saving on logout", "Allow users to specify larger borders"); prefixes are for build plumbing: `ci:`, `rpm:`, `debian:`, `.qubesbuilder:`. Five-year subject medians are 31-36 characters. Issue references are rare (1-10 commits per repo in five years). ben-grande's advice to a contributor: the `Fixes:` line goes in the body after a blank line, a subject of about 50 characters, body lines within 72 ([xfce4#31](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/31)). One commit per change; split series that conflict with each other are asked to become one PR ([i3#17](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/17)). marmarek merges with signed `Merge remote-tracking branch 'origin/pr/N'` commits.

## 6 PR descriptions

150 merged human PRs: median 8 visible words, p75 26, p90 64; since 2022 (49 PRs) median 9, p90 36. 13% reference an issue, 15% are empty, 2% show an image, none use `<details>`. Typical: one or two sentences of user-visible effect and cause, an upstream link when a patch or upstream bug is involved, the issue line. See each repo's file for examples. Closed PRs most often went to another repository or upstream ([xfce4#14](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/14), [xfce4#28](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/28)), changed a default by preference ([xfwm4#20](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20)), split one change into nine PRs ([i3#17](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/17)), or bumped upstream without a reason ([awesome#10](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/10)).

## 7 What reviewers ask for

marmarek reviews nearly everything (99 of 162 team comments across the six); ben-grande leads i3-settings (43 of its 66).
- **Does it fix a specific problem?** ([kde#19](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/19)) and does it work for existing installs ([kde#21](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/21)).
- **Upstream and the right repository**: [xfce4#28](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/28), [xfce4#14](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/14) ("Please open it against" xfce4-garcon).
- **Keep users' configs working**: new names instead of changed signatures ([awesome#3](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/3)).
- **Reuse Qubes tools instead of duplicating code**: [awesome#11](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/11), [i3-settings#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23).
- **Packaging details right**: [i3#29](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/29), [i3#49](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/49), [awesome#17](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/17).
- **Signed commits**: [i3#42](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/42).

## 8 Avoid

- Patches that were never offered upstream; patch lists that differ between spec and `series-debian.conf`.
- New defaults without saying what happens to existing users.
- Default changes that encode a preference.
- `qvm-*` subprocesses in loops, hardcoded `sys-*` names or pool names.
- Long PR bodies: 90% of merged PRs here are under 65 words.

## 9 Sources

The six repositories at the commits in their files; specs, `.qubesbuilder`, `series-debian.conf`, `debian/displace`, `update-xfce-config`. Data: the GitHub PR exports `prs/qubes-desktop-linux-{xfce4,xfce4-xfwm4,kde,i3,i3-settings-qubes,awesome}.jsonl` (2026-12-14), `data/pr_stats.json` (`_family_desktop_environments`), `data/commit_norms_5y_quiet_repos.json`, `data/review_stats.json`.
