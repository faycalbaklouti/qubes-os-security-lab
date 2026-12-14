# qubes-desktop-linux-menu

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python |
| Test | `PYTHONPATH=~/core-admin-client:~/desktop-linux-manager:~/core-qrexec:. xvfb-run ./run-tests.sh` |
| Lint | `black -l80 --check --diff .`; `pylint-3` (shared `.lint`); mypy on `qubes_menu` |
| Reuse | `qubes_menu/utils.py`: `run_detached`, `load_icon`, `show_error`, `parse_search`, `text_search`, `highlight_words`, `get_visible_child`, `add_to_feature`, `remove_from_feature` |
| Fixtures | `qubes_menu/tests/conftest.py` with `MockQubesComplete` |

Read at `7d605dea51e9` (main, 2026-12-14). PR data: 76 PRs (2021-08 to 2026-12). Commit data: non-merge commits since 2024-12-14.

## 1. What it is

The Qubes application menu (`qubes-app-menu`, `qubes_menu/`) and its settings tool (`qubes-appmenu-settings`, `qubes_menu_settings/`) for dom0 or a GUI domain. It lists qubes, their applications (from the `.desktop` files that qubes-desktop-linux-common generates from qube-provided data), favorites, system tools and search, and starts applications through `qubesadmin`.

## 2. Code style

- Python 3, GTK 3 with `GtkLayerShell` (`qubes_menu/appmenu.py:36-39`), UI in `qubes_menu/qubes-menu.glade`, light/dark CSS. LGPL-2.1-or-later headers (`qubes_menu/utils.py:1-19`).
- Formatting: black at **80** columns. CI's `checks:pylint` job extends the shared `.lint` template, whose default is `black -l80`; main is clean at `-l80` (26 files unchanged) and not at `-l88` (17 files would change). `.pylintrc` says `max-line-length=88`, which is only pylint's ceiling. Double quotes (533 vs 2). Recent history: "Blacken the code", "Format with black 26.5.1".
- pylint `.pylintrc` disables `fixme`, `invalid-name`, `broad-except`, `design`, `similarities`, `wrong-import-position`, `wrong-import-order`, `import-error`; tests are ignored (`ignore-paths=qubes_menu/tests`). Mock-related pylint noise may get a disable comment, long lines may not ([#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53)).
- Typing: `mypy` checks `qubes_menu` (`mypy.ini`, `check_untyped_defs`); 39% of functions annotated. For a false `None` complaint, add `assert x is not None` ([#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53)).
- Event loop: GLib's native asyncio policy when available, `gbulb` otherwise (`qubes_menu/appmenu.py:41-50`); qube state comes from `qubesadmin.events.EventsDispatcher` handlers (`qubes_menu/favorites_page.py:109-118`).
- Logging: `logger = logging.getLogger("qubes-appmenu")` (`qubes_menu/appmenu.py:62`), lazy `%s` args. No gettext: the menu has no translation setup, strings are English.
- Reuse `qubes_menu/utils.py`: `run_detached:34`, `load_icon:42`, `show_error:75`, `parse_search:88`, `text_search:96`, `highlight_words:112`, `get_visible_child:170`, `add_to_feature:183`, `remove_from_feature:200`.
- Text from qubes (app and qube names) goes into labels through `GLib.markup_escape_text` (`qubes_menu/utils.py:83,135,160-165`); keep that for any new markup. `Exec=` lines follow the desktop-entry quoting rules, not ad hoc splitting ([#1](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/1), [#66](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/66)).
- Test-only code stays out of the menu ("this is pure test logic, should not be in the main menu code", [#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53)). Store page names, not indexes ([#45](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/45)). Comments explain non-obvious return values ([#71](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/71)).

## 3. Tests and CI

pytest in `qubes_menu/tests/` (one file per page or module) and `qubes_menu_settings/test_menu_settings.py`. Fixtures in `qubes_menu/tests/conftest.py:34-52` use `MockQubesComplete` from core-admin-client; async tests use the local `asyncio_wrap` decorator (`conftest.py:104`) instead of pytest-asyncio ("tests: add custom asyncio wrapper instead of pytest-asyncio"). When an event changes state, the test triggers the event and calls `update_calls()` ([#55](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/55)). Search changes are also checked by hand against the queries in `testing_readme.md`.

CI (`.gitlab-ci.yml`):

    git clone https://github.com/QubesOS/qubes-core-admin-client ~/core-admin-client
    git clone https://github.com/QubesOS/qubes-desktop-linux-manager ~/desktop-linux-manager
    git clone https://github.com/QubesOS/qubes-core-qrexec ~/core-qrexec
    pip3 install --quiet -r ci/requirements.txt
    PYTHONPATH=~/core-admin-client:~/desktop-linux-manager:~/core-qrexec:. xvfb-run ./run-tests.sh   # checks:tests
    export PYTHONPATH=~/core-admin-client:.                                                         # checks:pylint
    black -l80 -v --diff --color --check --extend-exclude artifacts/ .
    pylint-3 --ignore=artifacts .
    mypy

`run-tests.sh` is `python3 -m coverage run -m pytest -vv qubes_menu/tests qubes_menu_settings "$@"`. The Debian build also runs pytest (`debian/rules`: `--test-pytest`), so test dependencies belong in `debian/control` Build-Depends ([#72](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/72)).

## 4. Packaging

- RPM `rpm_spec/qubes-desktop-linux-menu.spec.in` lists modules one by one (16 `.py` entries): add new files there. Debian uses pybuild (`PYBUILD_NAME = qubes-menu`) plus `make install`; data files must be in `setup.py` `package_data` (`setup.py:21-27`).
- Runtime dependencies debhelper misses are added by hand (`gir1.2-gtklayershell-0.1`, [#62](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/62)); a new core-admin-client API raises the required version ("Bump required core-admin-client version").
- Generated or cached files are made at install time, not build time ([#13](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/13)).
- `version` (1.2.11) changes only in marmarek's `version X` commits (9 in the window, 26 of 27 ever). PRs don't bump it or `debian/changelog`.

## 5. Commits

39 human non-version commits since 2024-12-14 (left out: 2 by hippalectryon, 1 by an `anon` identity, 1 from an AI-disclosed PR). Authors: marmarek 19, marmarta 12, ben-grande 5, three one-off contributors.

| Measure | Value |
|---|---|
| Subject median / p90 / max | 33 / 59 / 69 chars |
| `component: summary` | 36%: `ci:` 8, `tests:` 4, `debian:` 2; all lowercase after the prefix |
| Plain subjects | 24 of 25 capitalized imperative (`Fix ...`, `Add ...`, `Change ...`) |
| Body / median lines | 56% / 3 lines; 5% have lines over 72 |
| Issue references | 12 commits: bare `QubesOS/qubes-issues#N` (7, marmarek's habit), `For: <issue URL>` (3), `fixes QubesOS/qubes-issues#N` (2) |
| Size median / p90 | 2 files, 10 / 273 changed lines |

Merges are marmarek's signed `Merge remote-tracking branch 'origin/pr/N'` commits (59 of 59 merged PRs).

## 6. PR descriptions

55 merged PRs by maintainers and regular contributors: median 15 visible words, p75 33, p90 48; 47% reference an issue, 22% use a short bullet list, 9% mention testing, 2% show an image, 13% are empty, no headings, no `<details>`. The 4 merged AI-disclosed PRs have a median of 132 words.

- [#70](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/70) (marmarta, 24 words): the GTK cause and the user effect in two sentences.
- [#63](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/63) (contributor, 25 words): "After upgrade to Qubes 4.3, the power button in KDE menu only showed the logout option."
- [#76](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/76) (ben-grande, 29 words): why `active_template`, then `For:` and `Requires:` lines.

Closed without merge (9 human PRs): two 1350-line "development" PRs with 19 commits ([#12](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/12), [#13](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/13)); features the maintainer implemented differently ([#11](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/11) "The search got implemented in #16", [#68](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/68)); a fix in the wrong component ([#66](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/66): the bug was in `qubes-i3-xdg-autostart`); an unneeded workaround ([#64](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/64)).

## 7. What reviewers ask for

marmarta (67 comments) owns the design; marmarek (57) tests, packages and merges; ninavizz is asked for UX review ([#11](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/11)).
- **Behaviour changes are separate and configurable**: "Please move this one change to a separate PR (together with making it configurable)" ([#44](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/44)).
- **Less machinery**: "Please reduce the random overengineering" ([#71](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/71)); code judged "too complex and too fragile" should give way to a short hint ([#83](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/83)).
- **Follow the system**: theme from system settings, not a per-app switch ([#13](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/13)); desktop-entry spec for `Exec` ([#1](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/1)).
- **Tests pass and test the right thing**: [#76](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/76) "Shouldn't this check for `test-alt-dvm` specifically?"; [#45](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/45), [#55](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/55).
- **Lint and types**: [#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53), [#79](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/79) "pylint not happy (and it may be right here?)".
- **Docs for user-visible behaviour**: [#55](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/55), [#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53).
- **Signed commits**: [#84](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/84).

## 8. Avoid

- Reformatting at 88 columns (CI checks 80) or reformatting files the fix doesn't touch.
- Several features in one PR, or a default-behaviour change hidden inside a fix.
- Test hooks in production code; new pytest plugins (the repo removed pytest-asyncio on purpose).
- Splitting `Exec=` by hand; putting qube-provided names into markup unescaped.
- Long descriptions: past about 50 words you are far beyond what maintainers write here.

## 9. Sources

Commit `7d605dea51e9`; `.gitlab-ci.yml`, `.pylintrc`, `mypy.ini`, `run-tests.sh`, `testing_readme.md`, `debian/rules`, `setup.py`, `rpm_spec/qubes-desktop-linux-menu.spec.in`; shared CI `common.yml` (`.lint`) at qubes-continuous-integration `47b178b862fb`. Data: the GitHub PR export the PR export (2026-12-14) (76 PRs), `data/commit_norms_human.json`, `data/pr_stats.json`, `data/review_stats.json`.
