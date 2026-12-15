# qubes-manager

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python |
| Test | `make ui res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh` |
| Lint | `PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager` (no black in CI) |
| Reuse | `qubesmanager/utils.py`: `get_feature`, `get_boolean_feature`, `initialize_widget_for_property`, `initialize_widget_with_vms`, `initialize_widget_with_default`, `get_path_from_vm()`; cached `vm.state` over extra Admin API calls |
| Fixtures | `qubesmanager/tests/` (pytest-qt) on core-admin-client's mock app |

Read at `55a87fe7ae5d` (main, 2026-12-08). PR data: 200 most recently updated PRs (2021-01 to 2026-12). Commit data: non-merge commits since 2024-12-14.

## 1. What it is

The PyQt6 management GUIs for dom0 or a GUI domain: Qube Manager, qube settings, backup and restore, Template Manager, the template installer (`qvm-template-gui`), clone, boot-from-device and the log viewer (`qubesmanager/`). They act on qubes through `qubesadmin`; file paths picked inside a qube come back as untrusted text.

## 2. Code style

- PyQt6 with Qt Designer: forms live in `ui/*.ui`; `make ui` runs `pyuic6` into `qubesmanager/ui_*.py` and `make res` builds `qubesmanager/resources.py` (`Makefile`). Generated files are not committed (`make clean` deletes them, and the CI pylint job runs without them). Edit forms so Qt Designer can still open them: set limits in the `.ui` file ([#425](https://github.com/QubesOS/qubes-manager/pull/425)) and avoid markup Designer can't parse ([#329](https://github.com/QubesOS/qubes-manager/pull/329)).
- Formatting: **no black in CI** (`BLACK_ARGS` in `checks:tests` is unused; `common.yml` isn't included). `black -l88` would rewrite 26 of 31 files, so don't run it on files you don't otherwise change. Lines stay within 88 (`.pylintrc` `max-line-length=88`; longest line on main is 88). Quotes are mixed (1075 double, 635 single): follow the file. marmarta on a `# fmt: off` placed mid-function: "I don't think this is a good approach" ([#425](https://github.com/QubesOS/qubes-manager/pull/425)).
- pylint `.pylintrc` disables `missing-docstring`, `fixme`, `cyclic-import`, `duplicate-code`, `consider-using-f-string`, `wrong-import-order` and allows method names up to 40 characters. A justified `# pylint: disable` is fine ("IMO okay to add ignore comment", [#481](https://github.com/QubesOS/qubes-manager/pull/481)); over-long lines and trailing whitespace are not ([#411](https://github.com/QubesOS/qubes-manager/pull/411), [#313](https://github.com/QubesOS/qubes-manager/pull/313)).
- Typing is sparse (10% of functions annotated) and not checked by mypy; hints you add must be right ([#457](https://github.com/QubesOS/qubes-manager/pull/457)).
- Translations are Qt's: `self.tr(...)` or `QtCore.QCoreApplication.translate("Context", "...")` (`qubesmanager/utils.py:496-497`); `make res update_ts` refreshes `i18n/*.ts` (`README.md`).
- Reuse `qubesmanager/utils.py`: `get_feature:142`, `get_boolean_feature:149`, `initialize_widget_for_property:214`, `initialize_widget_with_vms:275`, `initialize_widget_with_default:318`, `initialize_widget_with_kernels:378`, `initialize_widget_with_labels:407`, `get_path_from_vm:470`, `handle_exception:526`, `run_asynchronous:569`, `run_synchronous:613`.
- Input from qubes: `get_path_from_vm` (`qubesmanager/utils.py:470-497`) reads at most 512 ASCII characters into `untrusted_path`, checks an allow-list regex, asserts no `../` or NUL, and raises a translated `ValueError` otherwise. Copy that shape for any new value read from a qube.
- Errors: catch `qubesadmin.exc.QubesException` and the refused-call case `QubesDaemonAccessError` (the GUI must work on a GUI domain with partial Admin API rights, see `qubesmanager/tests/test_refused_calls.py` and [#477](https://github.com/QubesOS/qubes-manager/pull/477)); tell the user with `QMessageBox.warning`; raise `exc.QubesException` with the cause ([#295](https://github.com/QubesOS/qubes-manager/pull/295) suggestions).
- Prefer cached state to extra Admin API calls ("based on vm.state, to cut down on direct Admin API calls", [#408](https://github.com/QubesOS/qubes-manager/pull/408)); use existing properties such as `vm.dvm_template` ([#478](https://github.com/QubesOS/qubes-manager/pull/478)) and existing parameters instead of new filter functions ([#443](https://github.com/QubesOS/qubes-manager/pull/443)).
- No `ctypes` ("please do not use ctypes there, definitely not a good idea", [#484](https://github.com/QubesOS/qubes-manager/pull/484)).
- GPL-2.0-or-later header with one copyright line per author (`qubesmanager/utils.py:1-23`).

## 3. Tests and CI

pytest with pytest-qt and qasync in `qubesmanager/tests/` (`test_qube_manager.py`, `test_vm_settings.py`, `test_backup.py`, `test_firewall.py`, `test_refused_calls.py`, `test_screenshots.py`, ...). The `test_qubes_app` fixture (`qubesmanager/tests/conftest.py:25`) is core-admin-client's `MockQubesComplete`; failing calls mean either the test or the core-admin-client mocks need an update ([#458](https://github.com/QubesOS/qubes-manager/pull/458)). Put a test next to related tests ([#469](https://github.com/QubesOS/qubes-manager/pull/469)), cover new lines ([#408](https://github.com/QubesOS/qubes-manager/pull/408)) and edge cases ([#430](https://github.com/QubesOS/qubes-manager/pull/430)).

CI (`.gitlab-ci.yml`):

    git clone https://github.com/QubesOS/qubes-core-admin-client ~/core-admin-client
    (cd ~/core-admin-client; if [ -f setup.py ]; then python3 setup.py egg_info; else python3 -m pip install --quiet --no-deps -e .; fi)
    git clone https://github.com/QubesOS/qubes-linux-utils ~/linux-utils
    (cd ~/linux-utils/imgconverter; sudo python3 setup.py install)
    pip3 install --quiet -r ci/requirements.txt
    PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager                        # checks:pylint
    make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh && coverage report   # checks:tests
    PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py   # checks:screenshots (after make ui res)

`run-tests.sh` runs coverage over `pytest -vv qubesmanager/tests` (the README's `python3 test_name.py -v` is outdated). openQA (`qubesmanager_backuprestore`, `simple_gui_apps`) runs on real installs; a deliberate look change needs new openQA reference screenshots, which only maintainers can update ([#412](https://github.com/QubesOS/qubes-manager/pull/412)).

## 4. Packaging

- Both package lists are explicit: `rpm_spec/qmgr.spec.in` (48 `.py` entries) and `debian/install`, which names every module, every generated `ui_*.py` and every test file. Adding, renaming or deleting a file means editing both, or the build breaks ("dh_install: warning: qubes-manager missing files", [#400](https://github.com/QubesOS/qubes-manager/pull/400)). A replaced file is removed from the repository too ([#382](https://github.com/QubesOS/qubes-manager/pull/382)).
- New `.desktop` files are installed by the `Makefile` `install` target and listed in `debian/install`.
- A changed dependency needs its reason ([#304](https://github.com/QubesOS/qubes-manager/pull/304)).
- `version` (4.4.0) and `rel` change only in marmarek's `version X` commits (15 in the window). PRs don't bump. Backports to `release4.2` stay on Qt 5 and are done by maintainers ([#394](https://github.com/QubesOS/qubes-manager/pull/394)).

## 5. Commits

107 human non-version commits since 2024-12-14 (left out: 6 by hippalectryon, 2 by an `anon` identity, 5 from AI-disclosed PRs). Authors: marmarta 25, Ali Mirjamali 24, ben-grande 18, fepitre 9, marmarek 8.

| Measure | Value |
|---|---|
| Subject median / p90 / max | 43 / 55 / 118 chars |
| `component: summary` | 16%, prefixes are module names: `ci:` 4, `tests:` 3, `qube_manager:` 2, `appmenu_select:` 2, `settings:` 2, `restore:`, `firewall:`, `template_manager:`; 16 of 17 lowercase after the prefix |
| Plain subjects | 84%, 83 of 90 capitalized imperative (`Fix ...`, `Add ...`, `Remove ...`, `Make ...`) |
| Body / median lines | 64% / 2 lines; 12% have a line over 72 |
| Issue references | 37 commits: `For: <URL>` 8, `Fixes: <URL>` 7, `fixes QubesOS/qubes-issues#N` 7, `references ...` 4, `resolves: <URL>` 4, `Related: <URL>` 3 |
| Size median / p90 | 2 files, 12 / 183 changed lines |

Merged PRs have a median of 1 commit; marmarek merges all of them (173 of 173) with a signed merge commit, and 24 of 53 merges since 2025 copy the PR description into it. Reviewers want one feature per commit with formatting and unrelated fixes in their own commits ([#425](https://github.com/QubesOS/qubes-manager/pull/425)), and messages that match the code ([#292](https://github.com/QubesOS/qubes-manager/pull/292)) without assuming the reader saw the discussion ([#458](https://github.com/QubesOS/qubes-manager/pull/458)).

## 6. PR descriptions

165 merged PRs by maintainers and regular contributors: median 12 visible words, p75 28, p90 57; 58% reference an issue, 10% mention testing, 2% show an image, 1% use headings, 8% bullets, 9% are empty, none use `<details>`. The 8 merged AI-disclosed PRs have a median of 95 words; the one marmarta praised as "perfectly concise" had 68 ([#470](https://github.com/QubesOS/qubes-manager/pull/470)).

- [#454](https://github.com/QubesOS/qubes-manager/pull/454) (marmarta, 13 words): one sentence of intent and `fixes QubesOS/qubes-issues#N`.
- [#461](https://github.com/QubesOS/qubes-manager/pull/461) (fepitre, 68 words): the wrong value, the one-line qubesd error in a code block, the fix.
- [#450](https://github.com/QubesOS/qubes-manager/pull/450) (ben-grande, 37 words): why, then `For:`, `Fixes:`, `Requires:` lines.

Closed without merge (10 human PRs): superseded by another PR ([#398](https://github.com/QubesOS/qubes-manager/pull/398), [#382](https://github.com/QubesOS/qubes-manager/pull/382), [#351](https://github.com/QubesOS/qubes-manager/pull/351)); a feature judged not worth its complexity ([#467](https://github.com/QubesOS/qubes-manager/pull/467): "complexity opens space for bugs and edge cases"); a feature that misbehaved when marmarek tried it ([#399](https://github.com/QubesOS/qubes-manager/pull/399)); WIP rewrites ([#283](https://github.com/QubesOS/qubes-manager/pull/283)).

## 7. What reviewers ask for

marmarek (129 comments) tests on real systems and openQA; marmarta (93) owns design and wording.
- **It works when the maintainer runs it**: "This doesn't work" with an openQA link ([#420](https://github.com/QubesOS/qubes-manager/pull/420)); "Have you tested this?" ([#451](https://github.com/QubesOS/qubes-manager/pull/451)); the standalone entry point must work too ([#288](https://github.com/QubesOS/qubes-manager/pull/288)).
- **Tests**: [#408](https://github.com/QubesOS/qubes-manager/pull/408), [#430](https://github.com/QubesOS/qubes-manager/pull/430), [#469](https://github.com/QubesOS/qubes-manager/pull/469).
- **Smaller design**: [#467](https://github.com/QubesOS/qubes-manager/pull/467) ("Do we actually need it?"), [#443](https://github.com/QubesOS/qubes-manager/pull/443), [#408](https://github.com/QubesOS/qubes-manager/pull/408).
- **Simple UI words and tooltips**: "Minor wording adjustments to be a bit simpler." ([#447](https://github.com/QubesOS/qubes-manager/pull/447)); a new setting gets an explaining tooltip ([#425](https://github.com/QubesOS/qubes-manager/pull/425)).
- **Commit hygiene**: [#425](https://github.com/QubesOS/qubes-manager/pull/425), [#292](https://github.com/QubesOS/qubes-manager/pull/292), [#458](https://github.com/QubesOS/qubes-manager/pull/458).
- **Packaging in sync**: [#400](https://github.com/QubesOS/qubes-manager/pull/400), [#304](https://github.com/QubesOS/qubes-manager/pull/304).
- **Human-written text**: "please do write as a person, the AI-written stuff is hard to read" ([#484](https://github.com/QubesOS/qubes-manager/pull/484)); an LLM-looking helper count draws suspicion ([#467](https://github.com/QubesOS/qubes-manager/pull/467)).

## 8. Avoid

- Running black over the repository or mixing reformatting into a fix; `# fmt: off` tricks.
- Editing generated `ui_*.py` instead of `ui/*.ui`; committing generated files.
- `ctypes`, extra Admin API calls per refresh, helper functions with one caller.
- Forgetting `debian/install` or the spec when files change.
- Bodies that explain the diff at length: maintainers here write about a dozen words.

## 9. Sources

Commit `55a87fe7ae5d`; `.gitlab-ci.yml`, `.pylintrc`, `Makefile`, `run-tests.sh`, `README.md`, `rpm_spec/qmgr.spec.in`, `debian/install`, `qubesmanager/utils.py`, `qubesmanager/tests/conftest.py`. Data: the GitHub PR export the PR export (2026-12-14) (200 PRs), `data/commit_norms_human.json`, `data/pr_stats.json`, `data/review_stats.json`.
