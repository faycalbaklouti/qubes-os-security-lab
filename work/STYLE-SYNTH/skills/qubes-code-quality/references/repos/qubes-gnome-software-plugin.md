# qubes-gnome-software-plugin

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | C |
| Test | none; `meson setup build && meson compile -C build` |
| Lint | none in CI |
| Reuse | follow the existing plugin code |
| Fixtures | none |

Read at `13c83e04b0a8` (master, 2026-08-27). PR data: the repository's only PR ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1), 2026-08). Commits: 7 since 2024-12-14, 11 in five years. Evidence is thin; where this guide is silent, follow upstream GNOME Software's plugin conventions and the shared Qubes rules.

## 1. What it is

A GNOME Software plugin for templates and qubes (`qubes-gnome-software-plugin-vm`): one C file, `src/gs-plugin-qubes/gs-plugin-qubes.c` (117 lines), built with meson. It turns off screenshot loading (QubesOS/qubes-issues#10983), removes launching apps from GNOME Software (apps installed in a template shouldn't run there), and quits GNOME Software when its window closes.

## 2. Code style

- GNOME C style as in upstream GNOME Software: 4-space indents (no tabs; "The indentation is weird - mix tabs and spaces?", [#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)), return type on its own line, a space before call parentheses (`g_application_quit (G_APPLICATION (user_data))`), aligned parameter lists (`gs-plugin-qubes.c:12-18`, line 17 for the call style), declarations at the top of the block. Lines stay within 80 columns.
- GObject boilerplate through `G_DEFINE_TYPE` (`gs-plugin-qubes.c:10`); plugin ordering through `gs_plugin_add_rule (...)` (lines 28-31).
- Logging with `g_warning`/`g_message`/`g_debug`; the log domain comes from meson (`-DG_LOG_DOMAIN="GsPluginQubes"`, `meson.build`).
- The plugin compiles against an unstable API (`-DI_KNOW_THE_GNOME_SOFTWARE_API_IS_SUBJECT_TO_CHANGE`, `-DGS_PLUGIN_API=...` from the installed `plugindir`). Check a change against the GNOME Software versions in the supported Fedora and Debian templates.

## 3. Tests and CI

No tests. CI (`.gitlab-ci.yml`) includes the `r4.3` base and host templates and, instead of `gitlab-vm.yml` (which "includes all the distributions"), only `gitlab-vm-fedora.yml` and `gitlab-vm-debian.yml`: it builds and installs the package for Fedora and Debian templates. marmarek moved the repository into the QubesOS organisation so that CI could test it ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)). A behaviour change is checked by hand: install the package in a Fedora and a Debian template, open GNOME Software, and record what changed (screenshot of the full screen).

Local build: `meson setup build && meson compile -C build` with the build dependencies from the spec (`gnome-software-devel`, `gsettings-desktop-schemas-devel`) or `debian/control` (`gnome-software-dev`, `gsettings-desktop-schemas-dev`).

## 4. Packaging

- `rpm_spec/gnome-software-plugin.spec.in` copies `meson.build` in as `Source1`, writes a `meson_options.txt` with a `qubes` option, and installs to `%{_libdir}/gnome-software/plugins-%{gs_plugin_version}/` with `%define gs_plugin_version 23` hardcoded. meson finds the plugin directory itself, so when GNOME Software changes its plugin API version the RPM `%files` path must change with it.
- Debian: `debian/gnome-software-plugin.install`; `debian/changelog` still holds a placeholder first entry (`Qubes OS <user@qubes-os.org>`, 2026-01-01).
- `version` 1.0.0 and `rel` 1; there has been no `version X` commit yet. Leave bumps to the maintainer as in the other repositories.

## 5. Commits

| Measure | Since 2024-12-14 (7) | 5 years (11) |
|---|---|---|
| Subject median / p90 | 20 / 38 chars | 20 / 38 chars |
| `component: summary` | none | 2 (`spec:`, `gitlab-ci:`) |
| Body present | 3 of 7 | 27% |

Authors: fepitre (CI, README, reformat), notmuchtohide (the plugin), one contributor (LICENSE). Subjects are short capitalized imperatives ("Quit Gnome Software when window closes", "Add Debian to the CI"). marmarek asked for the PR's two commits to be squashed into one ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)).

## 6. PR descriptions

One PR, 55 visible words: the issue it fixes and how, the second behaviour change, the supported distributions, and a request for C review. That shape (what it fixes, what else changes for users, where it runs) is the useful part; there is no second example to calibrate length against, so stay at or under that.

## 7. What reviewers ask for

- Consistent indentation, no tab/space mix ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)).
- One commit per change ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)).
- Code in the QubesOS organisation so CI runs before merge ([#1](https://github.com/QubesOS/qubes-gnome-software-plugin/pull/1)).

## 8. Avoid

- Re-enabling network fetches (screenshots, reviews) that the plugin turns off, or re-enabling app launching from a template.
- Hardcoding a plugin API version in new places; keep the one spec define in step instead.
- Tab-indented or mixed-indent C.

## 9. Sources

Commit `13c83e04b0a8`; `meson.build`, `.gitlab-ci.yml`, `rpm_spec/gnome-software-plugin.spec.in`, `debian/changelog`, `debian/gnome-software-plugin.install`, `src/gs-plugin-qubes/gs-plugin-qubes.c`, `README.md`. Data: the GitHub PR export the PR export (2026-12-14) (1 PR), `data/commit_norms_human.json`, `data/commit_norms_5y_quiet_repos.json`.
