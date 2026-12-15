# qubes-builderv2-github

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Python |
| Test | `./run-tests.sh "tests/test_command.py"` |
| Lint | `black -l80 --check --diff .` (shared `.lint`); mypy with qubes-builderv2 on `PYTHONPATH` and `MYPYPATH` |
| Reuse | `check_base64` and `validate_upload_component_command` in `utils/parse-command`; `sanitize_line(untrusted_line)` in `rpc-services/qubesbuilder.BuildLog` |
| Fixtures | `tests/conftest.py` and the dry-run switch `set_dry_run` |

Read at `4d5630e` (main, 2026-11-06). Commits: 35 since 2024-12-14. PRs: 34 (2022-09 to 2026-11), all by maintainers, all merged.

## 1. What it is

The glue between GitHub and builderv2 on the official build servers: a webhook service that runs in a network-facing qube (`webhooks/`), qrexec services the build qube offers to it (`rpc-services/qubesbuilder.TriggerBuild`, `qubesbuilder.ProcessGithubCommand`, `qubesbuilder.BuildLog`), the dispatcher `github-command.py`, build and upload actions and issue notifications (`githubbuilder/action.py`, `notify_issues.py`, `command_report.py`), and helpers in `utils/`. It reports build and upload status as comments and labels on qubes-issues and in the updates-status repository.

## 2. Code style

- Python modules carry the GPL header with `SPDX-License-Identifier: GPL-3.0-or-later` (`github-command.py:1-19`); f-strings throughout (352 uses); module-level `log` calls (`githubbuilder/action.py:333-349`); exceptions derive from `AutoActionError` (`githubbuilder/action.py:231,242`).
- Formatting is black at 80 columns over the whole repository (`lint` job with `DIR: $PWD`); there is no `.pylintrc`, so no pylint. mypy checks the files listed in `mypy.ini` (`githubbuilder/action.py`, `command_report.py`, `notify_issues.py`, `github-command.py`) with `check_untyped_defs`.
- The trust boundary is between the network-facing webhook qube and the build qube. Input crossing it keeps the `untrusted_` prefix until it is checked, and checks are allow-lists:
  - `rpc-services/qubesbuilder.TriggerBuild:27-48`: component name at most 64 characters, no `/`, `.` or space, not empty;
  - `utils/parse-command`: base64 alphabet check (`check_base64`, line 29) and exact field layout of signed commands (`validate_upload_component_command`, line 43);
  - `rpc-services/qubesbuilder.BuildLog:15-61`: `sanitize_line(untrusted_line)` and an allowed-characters filter for the directory name.
  The build qube acts only on commands inline-signed by a key in `trusted-keys-for-commands.gpg`, and deliberately ignores where the comment was posted (`README.md`, "Commands in GitHub issues comments"). New services follow the same pattern; reuse these checks rather than adding new parsing.
- `githubbuilder/notify_issues.py` reads component commit messages: it comments on every qubes-issues ticket they mention (`issue_re`, line 50) and announces a fix upload only for `Fixes` or `Closes`, one space, then `QubesOS/qubes-issues#N` or a full issue URL (`fixes_re`, lines 45-49). Changing these patterns changes notifications for every Qubes component; today `Fixes: <url>` with a colon doesn't match.
- Interfaces between qubes must tolerate the other side being updated separately (marmarek on https://github.com/QubesOS/qubes-builderv2-github/pull/18, about relying on a log file name format).

## 3. Tests and CI

`.gitlab-ci.yml`: `lint` (shared `.lint`), `mypy` (clones builderv2 at `${CI_QUBES_BUILDER_BRANCH:-main}` and runs `PYTHONPATH="$PWD/qubes-builderv2" MYPYPATH="$PWD/qubes-builderv2" mypy --install-types --non-interactive --junit-xml mypy.xml`), and pytest jobs (`test-common`, `test-action-*`, `test-rpc-*`, `test-command`, `test-command-report`, `test-notify`). All of them run automatically only on the `test` branch and are manual elsewhere; builderv2's `builderv2-github` trigger job runs this pipeline when builderv2 changes (`CI_RUN_INFRA_JOBS`).

Locally (needs `python3-pytest`, `python3-pytest-asyncio`, `python3-github`, `python3-psutil`, `sequoia-sq`, `sequoia-sqv`, `sequoia-chameleon-gnupg`):

    ./run-tests.sh "tests/test_command.py"
    ./run-tests.sh "tests/test_rpc.py -k _parse_"

Tests are pytest functions with fixtures in `tests/conftest.py` and a dry-run switch (`set_dry_run`, `tests/test_command.py:8`). Tokens reach tests through environment variables, never the command line (#9). A fix to notification logic comes with a test for the failure path too (#20).

## 4. Packaging

None. The build servers use it as a submodule of qubes-infrastructure (`build-infra/qubes-builderv2-github`), whose Salt states install the qrexec services and the webhook service.

## 5. Commits

| Measure | Value (35 commits) |
|---|---|
| Subject length, median / p90 | 41 / 62 characters |
| Prefix | 31%: `tests:` 5, `notify_issues:` 2, `updates-upload-repo:` 2, `ci:`, `action:` |
| Body present | 54%, median 2 lines, wrapped at 72 |
| qubes-issues reference | 20%, bare `QubesOS/qubes-issues#N` line (one `Fixes`) |
| Signed | 100% of commits and the 6 merges |
| Size, median | 1 file, 6 lines (p90 137) |

Authors: marmarek 24, fepitre 10, Rusty Bird 1.

## 6. PR descriptions

All 34 PRs are by maintainers: median 3.5 visible words, p75 21, p90 40; 41% empty; no headings, lists or folds; 18% reference an issue. Good examples:
- https://github.com/QubesOS/qubes-builderv2-github/pull/24 (59 words): why `sqv` rejected fresh signatures and why a 24-hour margin is acceptable.
- https://github.com/QubesOS/qubes-builderv2-github/pull/5 (67 words): what "release status" means for templates and the stricter condition that replaces the old check.
- https://github.com/QubesOS/qubes-builderv2-github/pull/32 (21 words): the change, opened with an honest "**Untested!**".

## 7. What reviewers ask for

marmarek gives 32 of 49 reviews, fepitre 17.
- **Correct behaviour on failure paths, with tests.** "This is wrong, it will notify failed upload as successful one." (https://github.com/QubesOS/qubes-builderv2-github/pull/20), followed by a request for a failed-upload test.
- **Secrets out of process arguments.** "I don't like tokens on the command line, even in CI." (https://github.com/QubesOS/qubes-builderv2-github/pull/9).
- **The right layer.** "shouldn't qubes-infrastructure simply write this file instead?" (https://github.com/QubesOS/qubes-builderv2-github/pull/10).
- **Several builders run at once.** Parallel instances create duplicate issues; handle that when touching notification code (https://github.com/QubesOS/qubes-builderv2-github/pull/33).

## 8. Avoid

- Widening what the build qube accepts from the webhook qube (new command fields, looser name checks) without the same allow-list style and a parse test.
- Acting on unsigned input, or trusting where a comment was posted.
- Assuming the service on the other side of qrexec has the same version.
- Tokens in command lines or logs.

## 9. Sources

- Code at `4d5630e`: `README.md`, `.gitlab-ci.yml`, `mypy.ini`, `run-tests.sh`, `github-command.py`, `githubbuilder/action.py`, `rpc-services/qubesbuilder.{TriggerBuild,BuildLog}`, `utils/parse-command`, `tests/test_command.py`; qubes-infrastructure `.gitmodules`.
- Threads: https://github.com/QubesOS/qubes-builderv2-github/pull/N for N = 5, 9, 10, 18, 20, 24, 32, 33.
