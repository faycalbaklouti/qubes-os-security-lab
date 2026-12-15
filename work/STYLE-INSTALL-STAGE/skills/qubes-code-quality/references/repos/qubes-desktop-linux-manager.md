# qubes-desktop-linux-manager

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python, Shell |
| Test | `PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run ./run-tests.sh` (pytest) |
| Lint | `black -l88 -v --diff --color --check .`; `PYTHONPATH=~/core-admin-client:~/core-qrexec python3 -m pylint --rcfile=.pylintrc qui qubes_config`; mypy on `qubes_config` |
| Reuse | `qubes_config/widgets/gtk_utils.py` (`show_error`, `ask_question`, `show_dialog_with_icon`, `load_icon`, `load_theme`, `resize_window_to_reasonable`), `get_feature`/`get_boolean_feature`, `_sanitize_line()` for updater output, `GLib.markup_escape_text()` for any string a qube controls |
| Fixtures | `qubes_config/tests/conftest.py` built on core-admin-client's `qubesadmin.tests.mock_app` (`MockQubesComplete`); never `unittest.mock.Mock` for qubes objects |

Read at `364dc8a94d3d` (main, 2026-12-12). PR data: 200 most recently updated PRs (2023-07 to 2026-12). Commit data: non-merge commits since 2024-12-14.

## 1. What it is

The dom0 / GUI-domain desktop tools: the tray widgets (`qui/tray/domains.py`, `qui/devices/`, `qui/tray/disk_space.py`, `qui/tray/updates.py`, `qui/clipboard.py`), the Qubes Update GUI (`qui/updater/`), and Global Config, Create New Qube and the policy editor (`qubes_config/`). Everything talks to qubesd through `qubesadmin` and its events; most text shown comes from qube names, features and device data, some of it set by less trusted qubes.

## 2. Code style

- Python 3, GTK 3 through PyGObject (`gi.require_version("Gtk", "3.0")`), UI in Glade files (`qubes_config/global_config.glade`, `qui/updater.glade`), styling in light/dark CSS pairs (`qubes_config/qubes-global-config-{base,light,dark}.css`).
- Formatting: black at 88 columns, enforced in CI and clean on main (`black -l88 --check .` leaves 122 files unchanged). The README says 88 "is an exception to the 80 limit used in other repositories" (`README.md`, "Code formatting"). Double quotes (3444 double vs 34 single string literals outside tests).
- pylint with `.pylintrc` (`max-line-length=88`; disabled: `broad-except`, `missing-docstring`, `invalid-name`, `design`, `duplicate-code`, `fixme`, `consider-using-f-string`, `wrong-import-position`, `wrong-import-order`). Inline `# pylint: disable=...` with a reason is accepted for mock-related noise ([menu#53](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/53) is the same team's guidance).
- Typing: mypy checks only `qubes_config` (`mypy.ini`: `files = qubes_config`, `check_untyped_defs = True`, tests excluded). 48% of `qubes_config` functions are annotated, 24% in `qui`. Annotate new `qubes_config` code; type stubs for `gi`, `dbus`, `lxml` live in `stubs/`. Wrong hints get questioned ([qubes-manager#457](https://github.com/QubesOS/qubes-manager/pull/457)).
- Strings: f-strings are the norm (120 vs 25 `.format()` and 3 `%`). Logging uses a module logger, `logger = logging.getLogger("qubes-global-config")` (`qubes_config/global_config/global_config.py:71`) or `"qubes-new-qube"`, with lazy `%s` arguments.
- Translations: each module sets `t = gettext.translation("desktop-linux-manager", fallback=True)` and `_ = t.gettext` (`qubes_config/global_config/basics_handler.py:56-59`). Wrap every user-visible string, apply `_()` to the constant itself ([#236](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/236)), and mark Glade labels `translatable="yes"` ([#252](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/252)).
- Reuse the helpers: dialogs `show_error`, `ask_question`, `show_dialog_with_icon`, `load_icon`, `load_theme`, `resize_window_to_reasonable` (`qubes_config/widgets/gtk_utils.py:76-343`); features `get_feature`, `get_boolean_feature`, `apply_feature_change` (`qubes_config/widgets/utils.py:37-67`); `run_asyncio_and_show_errors` (`qui/utils.py:50`). A new helper goes into the package's utils module and replaces local copies ([#353](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/353)).
- Errors: catch `qubesadmin.exc.QubesException` or the specific subclass (`QubesDaemonAccessError` for refused calls on a GUI domain, `QubesPropertyAccessError`), never broad `Exception` where a Qubes exception exists ([#300](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/300)); show it with `show_error`.
- Input from qubes: name it `untrusted_*` until cleaned. Updater output is read as `untrusted_line` and cleaned by `_sanitize_line()` (`qui/updater/progress_page.py:264-319`); the device agent checks names with `sanitize_domain_name(..., assert_sanitized=True)` and `DeviceSerializer.sanitize_str(...)` (`qui/tools/qubes_device_agent.py:75,134-139`). Text that goes into Pango markup is escaped with `GLib.markup_escape_text` or `html.escape` (`qubes_config/new_qube/new_qube_app.py:374`, `qubes_config/policy_editor/policy_editor.py:596`, `qui/utils.py:83`).
- Comments explain why and stay professional ("please rephrase this to be professionl", [#234](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/234)); non-obvious widgets get a comment ([#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262)). New files carry the GPL-2.0-or-later header with a `Copyright (C) <year> <name> <email>` line (`qui/updater/progress_page.py:1-20`).

## 3. Tests and CI

Tests are pytest under `qubes_config/tests/`, `qui/tests/`, `qui/updater/tests/`. Fixtures in `qubes_config/tests/conftest.py:61-113` build a fake system from core-admin-client's mocks (`MockQubesComplete`, `MockQube`, `QubesTestWrapper` from `qubesadmin.tests.mock_app`). Use those, not `unittest.mock.Mock` ("Do not use Mock", [#300](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/300)), and test behaviour, not a copy of the logic ([#330](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/330)). When a mock lacks a call, extend the mock in qubes-core-admin-client instead of patching around it here ([#328](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/328), [#345](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/345)). A fix adds a test for the changed function ([#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262)); reviewers read `codecov/patch` ([#303](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/303)).

CI (`.gitlab-ci.yml`, Fedora image), run the same locally:

    git clone https://github.com/QubesOS/qubes-core-admin-client ~/core-admin-client
    git clone https://github.com/QubesOS/qubes-core-qrexec ~/core-qrexec
    pip3 install --quiet -r ci/requirements.txt
    PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run ./run-tests.sh            # checks:tests
    PYTHONPATH=~/core-admin-client:~/core-qrexec python3 -m pylint --rcfile=.pylintrc qui qubes_config   # checks:pylint
    mypy                                                                             # checks:pylint
    black -l88 -v --diff --color --check --extend-exclude artifacts/ .               # checks:black
    PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run python3 -m pytest -vv qubes_config/tests/test_screenshots.py   # checks:screenshots

`run-tests.sh` is `python3 -m coverage run -m pytest -vv qubes_config/tests qui "$@"` (`Development_documentation.md` still says `./runtest.sh`). CI patches astroid before pylint (`pylint-astroid-workaround-2190.patch`), so a local pylint may differ; compare with main. openQA (`system_tests_gui_tools`) covers the widgets on a real install; maintainers trigger it with an `openQArun` comment.

## 4. Packaging

- RPM: `rpm_spec/qubes-desktop-linux-manager.spec.in` lists every installed module, Glade and CSS file (54 `.py` entries). A new or renamed file needs its `%files` line or the build fails ("rpm fails to build (%files not updated)", [#234](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/234)).
- Debian: `debian/rules` uses pybuild plus `make install`, no per-file list. New runtime or build dependencies go into both the spec and `debian/control` ([#226](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/226)), and a new dependency needs a reason ([#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).
- Versions: `version` (4.4.0) and `debian/changelog` change only in marmarek's `version X` commits (19 in the window, 95 of 96 commits ever touching `version`). PRs don't bump; the changelog lines are generated from commit subjects.
- Translations: `update_translations.sh` regenerates `locale/desktop-linux-manager.pot`; translations sync through Transifex (`.tx/`).

## 5. Commits

166 human non-version commits since 2024-12-14 (left out: 14 by hippalectryon, 4 by an `anon` identity, 7 from AI-disclosed PRs). Authors: marmarta 44, ben-grande 26, marmarek 21, Ali Mirjamali 19, fepitre 18, Piotr Bartman-Szwarc 17.

| Measure | Value |
|---|---|
| Subject length median / p90 / max | 41 / 52 / 67 chars |
| `component: summary` subjects | 29% (`updater:` 18, `ci:` 8, `global config:`/`Global config:` 8, `qui-domains:` 4, `tests:` 2); 43 of 48 lowercase after the prefix |
| Plain subjects | 71%, 114 of 118 capitalized imperative (`Fix ...`, `Add ...`, `Make ...`) |
| Trailing period | 0% |
| Body present / median lines | 68% / 2 lines; 9% of bodies have a line over 72 |
| Issue reference | 62 commits; forms: `fixes QubesOS/qubes-issues#N` (17), `For: <issue URL>` (15, ben-grande), bare `QubesOS/qubes-issues#N` (14), `Fixes: <URL>` (8), `resolves: <URL>` (7) |
| Size median / p90 | 2 files, 25 / 489 changed lines |

Merged PRs have a median of 1 commit. marmarek merges every PR with a signed `Merge remote-tracking branch 'origin/pr/N'` commit (157 of 157 merged PRs in the data); 35 of 78 merges since 2025 copy the PR description into that merge commit. Asked for in review: a line saying why ([#329](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/329)), a message that matches what the code does ([#323](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/323)), linter fixes squashed into the main commit ([#332](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/332)), and a subject about what the change does with the `Fixes` line at the end, using the issue URL or `QubesOS/qubes-issues#N`, never a bare `#N` ([#205](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205)).

## 6. PR descriptions

142 merged PRs by maintainers and regular contributors (AI-disclosed ones excluded): median 15 visible words, p75 32, p90 58. 59% reference an issue, 9% mention testing, 3% carry an image, 1% use headings, 9% bullets, 8% are empty, none use `<details>`. The 15 merged AI-disclosed PRs have a median of 118 words.

Typical shape: one to three sentences of what changed and why, then the issue line, sometimes `Requires:` for a companion PR. Examples:
- [#327](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/327) (marmarek, 46 words): cause, effect, limitation, issue line; "Do not rely on hardcoded list."
- [#323](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/323) (ben-grande, 17 words): `For:`, `Fixes:`, `Requires:` lines and one test sentence.
- [#367](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/367) (marmarta, 39 words): the symptom and why the simple fix is enough.

Closed without merge (18 human PRs): replaced by a maintainer's better approach ([#311](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/311), [#282](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/282), [#320](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/320)), a rejected behaviour change ([#315](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/315)), a mass reformat failing pylint ([#239](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/239)), split duplicates ([#205](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205)), obsolete ([#251](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/251)). AI-shaped text closed [#340](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/340): "not written for us, it's an LLM output describing what it do".

## 7. What reviewers ask for

marmarta reviews most code (210 comments), marmarek tests and merges (191), ben-grande reviews widely (88).
- **Tests with the real mocks**: [#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262) "This function should be covered by tests."; [#330](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/330), [#300](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/300).
- **Green CI**: "I don't want to merge a PR that fails pylint" ([#239](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/239)); black at 88 ([#275](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/275)).
- **Tested on a real system**: [#303](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/303) "Have you tested this PR locally?"; [#295](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/295); a CI screenshot passed but the real system was misaligned ([#339](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/339)); our GUI PRs must show a screenshot from a real Qubes system ([#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366)).
- **Simpler design**: [#243](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/243) "I think the signals are a bit overengineered here?"; [#331](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/331), [#364](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364); fix the cause in core when it lives there ([#321](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/321)).
- **Existing behaviour kept**: [#362](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362) broke disk-space notifications and "has a one-line fix".
- **Error handling**: Qubes exceptions, not broad ones ([#300](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/300)); edge cases like an empty iterator ([#317](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/317)).
- **Packaging kept in sync**: [#234](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/234), [#226](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/226).
- **Wording and docs**: user-facing terms ([#317](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/317) on "CTAP proxy"), simpler Glade text ([#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262)), document new behaviour ([#216](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/216)).
- **AI disclosure and own words**: "just a sentence saying it was used" ([#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)), and explanations "in your words, not with AI" (same PR).

## 8. Avoid

- Reformatting or long rewrites mixed into a fix; a whole-repo reformat that breaks pylint ([#239](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/239)).
- `Mock()` for qubes objects, tests that restate the code, workarounds for incomplete mocks in production code.
- Forgetting `%files`, `debian/control` or `_()`.
- Helpers duplicated per module, overengineered signal plumbing, micro-optimisations below a second ([#364](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364)).
- PRs for tools that belong in another repository ([#334](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/334)).
- Descriptions that narrate the diff or run past about 60 words; headings and bullet structure for a small fix.
- Unsigned commits ([#313](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/313)) and missing AI disclosure.

## 9. Sources

Commit `364dc8a94d3d`; `.gitlab-ci.yml`, `.pylintrc`, `mypy.ini`, `run-tests.sh`, `README.md`, `Development_documentation.md`, `rpm_spec/qubes-desktop-linux-manager.spec.in`, `debian/rules`; shared CI `common.yml` at qubes-continuous-integration `47b178b862fb`. Data: the GitHub PR export the PR export (2026-12-14) (200 PRs), `data/commit_norms_human.json`, `data/pr_stats.json`, `data/review_stats.json`, `data/commits.csv`.
