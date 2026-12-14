# qubes-desktop-linux-i3-settings-qubes

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python |
| Test | none; `make rpms`, then run the bar in an i3 session |
| Lint | none in CI |
| Reuse | the shared desktop-environment guide |
| Fixtures | none |

Read at `7eb0a20abfa8` (main, 2026-12-08). PR data: 29 PRs (2019-04 to 2026-12). Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments).

## 1. What it is

`i3-settings-qubes`: the Qubes i3 configuration (`i3.config`, `i3.config.keycodes`, installed as `/etc/i3/config.qubes`), the status bar `qubes-i3status` (`qubes-i3status.py`, which shows running qubes, disk, battery and network through `qubesadmin`), `qubes-i3-sensible-terminal` (opens a terminal in the focused qube, optionally as another user) and `qubes-i3-xdg-autostart`.

## 2. Code style

- `qubes-i3status.py`: double quotes, f-strings, black-clean at 80 columns (not checked by CI; "Fix pylint and black error and improve netvm query" shows contributors keep it clean). It prints the i3bar JSON protocol on stdout, so errors go to stderr ([#27](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/27)). Data comes from `qubesadmin` with its event-driven cache ([#26](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/26)), never from `qvm-*` subprocesses ([#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23)); avoid repeating expensive calls ([#12](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/12)).
- Output read from a qube is named `untrusted_*` (`untrusted_stdout, _ = vm.run(...)`, [#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23)).
- Shell scripts: `qubes-i3-sensible-terminal` runs under `#!/usr/bin/bash --posix` and sets `IFS` explicitly (lines 1-5); `qubes-i3-xdg-autostart` is bash with `set -eu`. Prefer builtins to external commands ([#25](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/25)).
- Comments follow the Qubes coding style and don't restate the code; write `GUIVM` or "GUI domain" for people and `guivm` for the property ([#24](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/24)).
- Use global properties, not names: `app.default_audiovm` rather than `sys-audio`, `qubes-prefs default-pool` rather than `lvm` ([#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23), [#1](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/1)).

## 3. Tests and CI

`.gitlab-ci.yml` includes the `r4.2` and `r4.3` templates (builds only). The README builds locally with `sudo dnf install -y $(cat build-deps.list)` and `make rpms`. No tests: run the bar in an i3 session; to see how many Admin API calls it makes, ben-grande enables `qubesd --log-dom0-call` ([#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23)).

## 4. Packaging

- `Makefile` `install` copies the configs as `*.qubes` and the scripts into `/usr/bin`; the spec swaps the configs in with `%settings_replace` (`i3-settings-qubes.spec.in:44-46`), Debian with `debian/displace`.
- `version` 1.18, `rel` 1; marmarek bumps (7 `version X` commits since 2024-12-14).

## 5. Commits

19 human non-version commits since 2024-12-14: subject median 37, p90 50 characters; 11% prefixed; 79% have a body (median 3 lines, the highest share in this family); 6 reference an issue (`Fixes QubesOS/qubes-issues#N`, `Fixes: <URL>`). Three commits carry `Signed-off-by:` (one contributor's habit). Authors: ben-grande 7, marmarek 5, Atrate 4. Subjects: "Scope LANG=C to dmenu in i3 config", "Print error messages to stderr in qubes-i3status.py".

## 6. PR descriptions

26 merged human PRs: median 9 visible words, p75 22, p90 69; 27% reference an issue, 12% are empty.
- [#27](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/27) (contributor, 14 words): "Error messages would otherwise mess up the JSON we output on stdout."
- [#19](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/19) (marmarek, 23 words): what is installed and why no config change is needed.
- [#26](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/26) (ben-grande, 44 words): the log spam, the cost, the fix.

andrewdavidwong asked three times for `Fixes`/`Closes` in the PR text so GitHub links the issue, since a commit-message reference didn't ([#17](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/17), [#24](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/24), [#27](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/27)).

## 7. What reviewers ask for

ben-grande (43 of 66 team comments), marmarek (17), andrewdavidwong (4): Admin API use and call volume ([#23](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/23), [#12](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/12)), shell builtins ([#25](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/25)), comment style and terms ([#24](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/24)), the right repository (a browser shortcut belongs with qubes-desktop-linux-common's focused-qube work, [#25](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/25)), working from a GUI domain, not only dom0 ([#9](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/9)).

## 8. Avoid

- `subprocess` calls to `qvm-*` in the bar loop; anything on stdout that isn't i3bar JSON.
- Hardcoded qube or pool names; dom0-only tools such as direct `qrexec-client` in code that also runs in a GUI domain.
- Comments that narrate the code.

## 9. Sources

Commit `7eb0a20abfa8`; `qubes-i3status.py`, `qubes-i3-sensible-terminal`, `qubes-i3-xdg-autostart`, `i3-settings-qubes.spec.in`, `Makefile`, `README.md`, `.gitlab-ci.yml`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_human.json`, `data/pr_stats.json`, `data/review_stats.json`.
