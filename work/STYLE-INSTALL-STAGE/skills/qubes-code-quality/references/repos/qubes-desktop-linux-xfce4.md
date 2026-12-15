# qubes-desktop-linux-xfce4

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Shell |
| Test | none; check in an Xfce session on a new and an existing profile |
| Lint | none in CI |
| Reuse | the numbered migration steps of `update-xfce-config` (add the next step for a new default) |
| Fixtures | none |

Read at `ca3b66e8c793` (main, 2026-11-16). PR data: 39 PRs (2016-03 to 2026-12). Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments).

## 1. What it is

`xfce4-settings-qubes`: the default Xfce setup of dom0 or an Xfce GUI domain. It ships the panel layout (`xfce4-panel-qubes-default.xml`), xsettings, window manager, desktop, session, power-manager and keyboard-shortcut defaults (`*.xml`), screen-lock autostart entries, session snippets (`etc/X11/...`), and `update-xfce-config`, which migrates existing users' settings at login.

## 2. Code style

- xfconf XML with 2-space indents and escaped key names (`&lt;Alt&gt;F1`, `xfce4-keyboard-shortcuts.xml:1-8`).
- `update-xfce-config` is POSIX `sh` with `set -eu`, a lock file and numbered migration steps (lines 36-52). A default that existing users should get adds the next step, `if [ "$UPDATE_CONFIG_DONE" -lt 4 ]; then ...; fi`, and sets `UPDATE_CONFIG_DONE=4`. Use `reset_xfconf_if_default` / `reset_xfcommand_if_default` (lines 12-35) so only values still at the old default change; users with their own shortcut list keep it (lines 43-49).
- Menu layout belongs to qubes-desktop-linux-xfce4-garcon ("Please open it against" that repo, [#14](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/14)); window manager behaviour to the xfwm4 package and upstream Xfce ([#28](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/28)).
- Prefer settings that adapt to the user's setup over fixed values: the panel uses output `Primary`, not a monitor name ([#31](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/31)).

## 3. Tests and CI

`.gitlab-ci.yml` includes the `devel` base, host and VM templates: dom0 RPM, template RPM and Debian builds and installs (`.qubesbuilder`). No tests. Check a change in an Xfce session on a new profile and on an existing one, for example with `xfconf-query -c xfce4-keyboard-shortcuts -lv`. A default that misbehaves on a new Fedora is reverted quickly ("Revert \"Disable forced DPI to fix font kerning\"").

## 4. Packaging

- `Makefile`: `install-common` plus `install` (rpm, `xinitrc.d`) or `install-debian` (`Xsession.d`).
- Replaced Xfce files ship as `*.qubes`: rpm `%settings_replace` lines and the `REPLACEFILE` list in `%postun` (`xfce4-settings-qubes.spec.in:38-66` and below), Debian `debian/displace` (same five files). A newly replaced file is added to the `Makefile`, both spec lists, `%files`, `debian/displace` and `debian/install`.
- `version` 4.2.5, `rel` 1; marmarek bumps.

## 5. Commits

5 human non-version commits since 2024-12-14 (3 more by hippalectryon left out); 15 in five years: subject median 33, p90 45 characters; 27% prefixed (`ci:`, `rpm:`, `.qubesbuilder:`); 67% have a body; 7 reference an issue. One contributor commit put a 189-character subject with `Fixes:` in it; ben-grande asked for the `Fixes:` line in the body, a subject near 50 characters and body lines within 72 ([#31](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/31)).

## 6. PR descriptions

28 merged human PRs: median 8.5 visible words, p75 27, p90 48; 21% reference an issue, 14% are empty.
- [#32](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/32) (marmarek, 22 words): "Looks like default forced 96 DPI breaks font kerning on Fedora 44."
- [#30](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/30) (marmarek, 28 words): the broken icon, the upstream issue link, `Related to`.
- [#23](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/23) (contributor, 11 words): why `qvm-xkill`, then `Fixes`.

## 7. What reviewers ask for

marmarek (28 of 33 team comments), ben-grande (5): edge cases of a new default ("What happens if there is no primary display?", [#31](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/31)), upstream first ([#28](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/28)), the right repository ([#14](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/14)), no patching of other components' dialogs ([#34](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/34)), documentation links to the page that covers the topic ([#38](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/38)).

## 8. Avoid

- A changed default without a migration step or a note on existing users.
- Monitor names, qube names or tabs in the XML.
- Menu or window-manager changes in this repository.

## 9. Sources

Commit `ca3b66e8c793`; `Makefile`, `xfce4-settings-qubes.spec.in`, `debian/displace`, `update-xfce-config`, `xfce4-keyboard-shortcuts.xml`, `.gitlab-ci.yml`, `.qubesbuilder`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`.
