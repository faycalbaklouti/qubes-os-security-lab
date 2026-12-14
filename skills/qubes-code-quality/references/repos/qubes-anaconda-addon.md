# qubes-anaconda-addon

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | Python |
| Test | `./qb -c anaconda-addon -d host-fc41 package fetch prep build`, then a first-boot `initial-setup` run (GUI and TUI) |
| Lint | none in CI (formatted with black's default 88 columns; `python3 -m py_compile` on touched files) |
| Reuse | `BaseQubesTask.run_command` and `to_camel_case`/`CamelCaseWrap` in `utils.py` |
| Fixtures | none |

## 1. What it is

Native Python 3 Anaconda / `initial-setup` first-boot addon (`org_qubes_os_initial_setup`) that configures a freshly installed Qubes OS dom0: default kernel, LVM thin pool (`vm-pool`), TemplateVM installation, Salt-driven system/default/Whonix/USB qubes, networking, and default DisposableVM. It provides a D-Bus service (`org.fedoraproject.Anaconda.Addons.QubesInitialSetup`), a GTK 3 / Glade GUI spoke, and a `simpleline` TUI spoke.

## 2. Code style

- Python 3 only (15 `.py` files, 2,577 lines), plus one Glade 3.40 XML file (`org_qubes_os_initial_setup/gui/spokes/qubes_os.glade`) and two D-Bus files (`dbus/`).
- Formatting: 4-space indentation, double quotes (491 double vs 9 single), formatted with `black` default **88-column** line length (`2fca23398cfc`, `Apply python-black`; 68 lines sit in 81-88 chars, only 9 long UI strings exceed 88). Do not reformat untouched lines with `black -l80`.
- License headers: Qubes GPLv2+ header in `service/` and `utils.py`; Red Hat + Qubes GPLv2+ header in GUI/TUI spokes.
- Imports: call `gi.require_version(...)` before `from gi.repository import ...` (`gui/__init__.py:7-14`, `gui/spokes/qubes_os.py:36-40`); call `init()` before importing `QubesInitialSetup` in `service/__main__.py:24-28` (`# pylint:disable=wrong-import-position`); never import `gui` in `org_qubes_os_initial_setup/__init__.py:1-5` (breaks headless startup).
- Typing: mostly untyped (124/165 functions), except `service/qubes_interface.py` (38/41 typed), where `dasbus` `@dbus_interface` requires explicit annotations (`Bool`, `Tuple[str, str]`, `List[str]`, `str`, `Dict[str, str]`) on manual `@property`/setter pairs (`qubes_interface.py:46-73`), plus 3 helpers in `utils.py`.
- Naming and option wiring: snake_case attributes in `QubesInitialSetup.properties` map to CamelCase D-Bus properties via `to_camel_case` and `CamelCaseWrap` (`utils.py:251-263`, `qubes.py:137-146`). Adding a user-configurable option touches all 7 files: `utils.py`, `service/kickstart.py`, `service/qubes.py`, `service/qubes_interface.py`, `service/tasks.py`, `gui/spokes/qubes_os.py`, and `tui/spokes/qubes_os.py` (`7da0ac1`).
- Logging and errors: `logging.getLogger(__name__)` (`qubes.py:56`, `tasks.py:32`), `get_module_logger(__name__)` (`kickstart.py:26`), `logging.getLogger("anaconda")` in GUI (`gui/__init__.py:48`). This repo does not import `qubes.exc`; it raises `KickstartValueError` (`kickstart.py:98-113`), `Exception` (`tasks.py:64,108,284`), and `ValueError` (`gui/spokes/qubes_os.py:869`).
- Validation and command execution: execute dom0 commands via `BaseQubesTask.run_command` -> `pyanaconda.core.util.startProgram(..., root=sys_root)` (`tasks.py:36-66`) or `subprocess.check_output([...])` (`utils.py:119,187,204`) with list args, never `shell=True`. Validate kickstart options against `QubesData.bool_options` and explicit branches (`kickstart.py:86-113`). Reuse `utils.py` helpers (`is_usb_device`, `usb_keyboard_present`, `started_from_usb`, `is_disp_preload_available`, `get_default_tpool`, `get_template_*`). Disable one-shot Salt pillars after `state.highstate` via `post_disabled_pillars` (`tasks.py:238,280-281`, `2e0429e`).

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml`. CI only runs RPM `prep`, `build`, `install`, and `repro` for `host-fc41`; no `black`, `pylint`, `mypy`, or unit tests run in CI, and the repository contains no test suite.

```
./qb -c anaconda-addon -d host-fc41 package fetch prep build
python3 -m py_compile org_qubes_os_initial_setup/*.py org_qubes_os_initial_setup/*/*.py org_qubes_os_initial_setup/*/*/*.py
```

Verify behavioral changes live in a Qubes OS R4.3 first-boot `initial-setup` run (GUI and TUI, plus kickstart `%addon org_qubes_os_initial_setup` if touched).

## 4. Packaging

- RPM only (`BuildArch: noarch`, `qubes-anaconda-addon.spec.in:1-46`, `.qubesbuilder:1-4` target `host`).
- Uses `Version: @VERSION@` (`4.3.4`), fixed `Release: 1%{?dist}` (no `rel` file, no `Epoch`), and a static `%changelog` (no `@CHANGELOG@`). Installs `dbus/*.{conf,service}` into `%{_datadir}/anaconda/dbus/` and `org_qubes_os_initial_setup` into `%{_datadir}/anaconda/addons/`.
- Only maintainers (`marmarek`: 24, `fepitre`: 1) bump `version` in standalone `version 4.3.x` commits; PRs must not touch `version` or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 8 non-merge commits (0 excluded).

- Subject length: median 25.5 chars, p90 42.0, range 13-42 (all 97 non-merge commits: median 34, p90 53.8). Zero trailing periods.
- Prefixes: 0/8 since 2024-12-14 (10/97 historically: `rpm:`, `travis:`, `ci:`). Code commits use plain sentence-case imperative subjects (4/8); version bumps use lowercase `version 4.3.x` (4/8).
- Bodies and trailers: all 4 code commits since 2024-12-14 have bodies (median 3 non-empty lines; 43/97 historically). Ben Grande uses full-URL trailers `Fixes: https://github.com/QubesOS/qubes-issues/issues/N` and `For: https://github.com/QubesOS/qubes-issues/issues/N` (3/4); earlier commits use `Fixes QubesOS/qubes-issues#N` (6/97) or bare `QubesOS/qubes-issues#N` (14/97).
- Granularity: median 1 file per commit (up to 7 files when wiring a new option across all layers in `7da0ac1`). Zero fixup/revert commits.
- Authors since 2024-12-14: Marek Marczykowski-Górecki (5), Ben Grande (3).

## 6. PR descriptions

From 30 PRs in the dataset: 26 merged kept, 0 closed unmerged kept, 1 open kept (`#28`), 3 excluded (`#27` and `#29` by `hippalectryon-0`; `#30` by `faycalbaklouti`).

- Visible words (26 merged kept): median 11.5, p75 31.5, max 117 (2 empty bodies). Maintainers (`MEMBER`, n=21): median 14. External contributors (n=5): median 4 (up to 73 in `#23`).
- Structure: plain paragraphs or short numbered/bullet lists (`5/26`); 0/26 headings, 0/26 `<details>` folds, 0/26 code blocks. 19/26 (73%) reference issues (`QubesOS/qubes-issues#N`, `Fixes QubesOS/qubes-issues#N`, or `For:`/`Fixes:` full URLs); cross-repo dependencies use `Requires: <PR URL>` (`#9`, `#23`).
- Examples:
  - https://github.com/QubesOS/qubes-anaconda-addon/pull/26 (33 words, external): `"Disable preload pillar post installation to avoid enforcing preloading"` (concise why + `Fixes:` URL).
  - https://github.com/QubesOS/qubes-anaconda-addon/pull/11 (49 words, maintainer): `"Previously the default was chosen at GUI side"` (numbered selection order).
  - https://github.com/QubesOS/qubes-anaconda-addon/pull/21 (17 words, maintainer): `"Do not hardcode qubes_dom0, but use the name that was detected earlier"`.
- Closed unmerged: none (0/30). Counterexample: `#30` (`faycalbaklouti`, 485 visible words + folds) is ~42x the repo median.

## 7. What reviewers ask for

- Storage layout coverage: test non-LVM setups (`"Have you tested it with non-lvm install? Like btrfs one, or plain static partitions."`, https://github.com/QubesOS/qubes-anaconda-addon/pull/7).
- Kickstart round-trip and state boundary: serialize every config setting (`"properly serialized/deserialized in kickstart file. See __str__ and handle_line"`, https://github.com/QubesOS/qubes-anaconda-addon/pull/7), and keep runtime system state separate from saved config (`"not part of the configuration - rather system state"`, https://github.com/QubesOS/qubes-anaconda-addon/pull/7).
- UI gating on system limits: check hardware prerequisites in UI instead of silently skipping later (`"uncheck the option if it's less than 16GB"`, https://github.com/QubesOS/qubes-anaconda-addon/pull/23).
- Deprecation hygiene: prefer current `pyudev` APIs (`"Avoids introducing a new deprecation warning."`, https://github.com/QubesOS/qubes-anaconda-addon/pull/18).
- Manual installer testing: PR openQA jobs do not cover the installer (`"Pull request tests do not include installer, so I do that manually."`, https://github.com/QubesOS/qubes-anaconda-addon/pull/23).
- Note on `#30`: an external reviewer questioned Black's 88-column wrapping parentheses and withdrew (`"Okay."`) once shown `black`'s wrap behavior; do not treat `#30` as a ban on Black wrapping.

## 8. Avoid

- Running `black -l80` on the whole repo (reformats 68 lines; codebase uses Black's default 88).
- Trying to dynamically generate `dasbus` properties on `QubesInitialSetupInterface` (`qubes_interface.py:46-48`).
- Importing `qubes` / `qubes.exc` (not a dependency of the addon) or importing `gui` from `org_qubes_os_initial_setup/__init__.py`.
- Leaving one-shot Salt pillars enabled after `state.highstate` so they later override user settings (`2e0429e`), or forgetting TUI parity when adding GUI options.
- Bumping `version` or editing `%changelog` in a PR.

## 9. Sources

- Commit read: `d19b7de1a14db30e59918a16077499faa7c2bb16` (`main`, 2026-09-10)
- Links: https://github.com/QubesOS/qubes-anaconda-addon, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
