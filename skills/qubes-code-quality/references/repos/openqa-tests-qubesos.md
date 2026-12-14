# openqa-tests-qubesos

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Perl, Python |
| Test | the affected openQA job (an `openQArun` comment on the PR, or a private openQA instance) |
| Lint | none in CI |
| Reuse | `assert_script_run`, `script_run`, `script_output`, `$self->save_and_upload_log(...)`, `upload_logs(..., failok => 1)` and `post_fail_hook` in `lib/installedtest.pm` |
| Fixtures | the existing test modules and `lib/` helpers |

Read at `75ca7bd` (main, 2026-12-11). Commits: `git log --since=2024-12-14 --no-merges` (312 commits, 302 after excluding 8 by the AI account and 2 by an `anon` identity). PRs: 68 (2019-04 to 2026-12), of which 47 merged PRs by maintainers and regular contributors.

## 1. What it is

The openQA test distribution for Qubes OS, run by os-autoinst on openqa.qubes-os.org: Perl test modules (`tests/*.pm`), shared Perl libraries (`lib/`), screen needles (`needles/`), job templates (`templates.json`), files copied into the system under test (`extra-files/`), and Python tools that report results to GitHub PRs (`utils/`, `api/`). Nothing here is packaged or built by the builder; the openQA host runs a clone of `main` in `/var/lib/openqa/tests/qubesos` (`README:3`).

## 2. Code style

Perl test modules (97 `.pm` files, 96 indented with 4 spaces):
- Start with the GPL header, then `use base "installedtest"; use strict; use testapi;` and further `use` lines for libraries (`tests/whonixcheck.pm:1-21`). One `sub run { my ($self) = @_; ... }`, and the file ends with `1;` (`tests/whonixcheck.pm:23-24,75`).
- Use the openQA test API the way the existing tests do: `assert_script_run` (482 uses) to fail on a non-zero exit, `script_run` (584) when the result is checked by hand, `script_output` (22) to read output from the system under test, `assert_and_click`/`assert_screen` with needles, `x11_start_program('xterm')`, `select_root_console()` (`lib/serial_terminal.pm:99`) before typing commands outside the GUI.
- Collect logs with the library helpers, not ad-hoc code: `$self->save_and_upload_log($cmd, $file, {timeout => ..., failok => 1})` (`lib/installedtest.pm:284`), `upload_logs(..., failok => 1)` for optional files. `post_fail_hook` (`lib/installedtest.pm:344`) already gathers `xl info`, `lspci` and screenshots.
- Report non-fatal problems with `record_info('fail', "...", result => 'fail')` and `die` at the end, as `tests/whonixcheck.pm:58-72` does, so later checks still run.
- Release differences are branches on test variables: `check_var("VERSION", "4.0")` in `main.pm:49` (37 uses across modules), `get_var('TEST_TEMPLATES')` (165 `get_var` calls). Keep older releases working; reviewers ask for this (section 7).
- Scheduling lives in `main.pm` (`autotest::loadtest "tests/<name>.pm"` under `get_var` conditions). A new test variable is documented in `README` under "Variables used in tests" (`README:36`).
- Needles are pairs `needles/<test>-<tag>-<YYYYMMDD>.json` and `.png`. The JSON lists match areas and `tags`; release-specific needles add an `ENV-VERSION-4-2` style tag (`needles/tor-browser-ipcheck-ok-20231017.json`), project-specific ones an `ENV-<project>` tag (marmarek on PR #25).
- Packages the system tests need in dom0 go into `extra-files/system-tests/dom0.sls`, guarded by `grains['osrelease']` where a package only exists on some releases (`dom0.sls:22,26,37`).

Python tools (`utils/`, `api/`, `extra-files/*.py`): no formatter or linter runs on them. Keep the style of the file you edit (for example `utils/github_reporting.py` uses single blank lines between functions and f-strings) and don't reformat untouched lines.

Output from the system under test (console text, uploaded logs, JUnit XML) is test data, not a trust boundary. The one network-facing service is `api/gitlab_api.py`: it checks the GitHub webhook HMAC before parsing the body, which it names `untrusted_data` (`verify_webhook_obj`, lines 223-231), validates GitLab job tokens against owner, repo, branch and job allow-lists (`verify_if_job_allowed`, lines 186-221), and acts only on `openQArun` comments from allow-listed users. Reuse those checks for any new endpoint, and keep tokens out of copied request data (marmarek on PR #50: copy `req_params` "otherwise it will still point at the same mutable object, and will get the token too").

## 3. Tests and CI

There is no CI in this repository (no `.gitlab-ci.yml`, no workflows) and no unit tests. marmarek on PR #36: "I don't think this repo has any tests, there are no packages built here."

A change is verified by running the affected openQA job:
- Maintainers schedule jobs on openqa.qubes-os.org, for example `openqa-cli api isos -X post VERSION=4.3 BUILD=$(date +%Y%m%d%H) DISTRI=qubesos ARCH=x86_64 FLAVOR=update UPDATE=1 ...` (`README:15`), or from a PR with an `openQArun` comment that may add `TEST=` and `MACHINE=` filters (commit `852752a`). PRs labelled `openqa-pending` across QubesOS are collected into combined test runs by the CI scripts in qubes-continuous-integration (`scripts/get-prs-sourcesv2`).
- Contributors without access can run a private instance: `openqa_vm_setup.md` says such a VM suffices for installation, dom0 package and boot-time tests, not the heavy integration tests. Otherwise ask in the PR; the reviewer posts the run link and the failing step, for example `https://openqa.qubes-os.org/tests/<id>#step/<module>/<n>`.
- `utils/github_reporting.py --show-results-only` runs against the public openQA API without posting (marmarek on PR #38).

What a PR is expected to carry: a run (or a request for one) showing the new or changed module passing on the current release, and still passing or skipped on the older release it supports.

## 4. Packaging

None. The openQA host clones the repository to `/var/lib/openqa/tests/qubesos` (`README:3`). `templates.json` is only a backup of job templates edited in the web UI (`README:23`); don't hand-edit it in a PR unless a maintainer asks, and dump it with `openqa-dump-templates --json | jq -S`.

## 5. Commits

| Measure | Value (302 commits) |
|---|---|
| Subject length, median / p90 | 40 / 58 characters (7.6% over 60) |
| `component: summary` prefix | 8.3% (`api:`, `windows:`, `setup-video:`); most subjects are plain sentences |
| First word capitalized | 91%; final period 0.7% |
| Body present | 62%, median 2 lines, wrapped at 72-79 |
| Issue reference in body | 4.3% (bare `QubesOS/qubes-issues#N` or URL, `For: <url>`); `Fixes QubesOS/qubes-issues#N` 0.3% |
| Files per commit, median / p90 | 1 / 15 (33 needle-only commits such as "Update needles for F45") |
| Signed commits | 15%; PR merges are unsigned (24 of 24) |
| Authors | marmarek 257, deeplow 22, ben-grande 8, fepitre 5, marmarta 3 |

Subjects are imperative and say what the test now does ("Handle new MS Edge firstrun wizard"); bodies give the reason in two or three lines. Needle refreshes go in their own commit (33 needle-only commits); needles for a new or changed test travel with that test (16 commits touch both). PRs are merged by marmarek with `Merge remote-tracking branch 'origin/pr/N'`.

## 6. PR descriptions

Merged PRs by maintainers and regular contributors (47): median 11 visible words, p75 22, p90 124. Maintainers' own PRs median 4 words; other contributors 23. 26% have an empty body, 4% headings, 11% bullet lists, none use `<details>`. 30% reference an issue or PR, usually an outside tracker or a sibling PR ("Should only be merged after #16"). 38% mention testing; 5 of 47 bodies link an openQA run, and run links appear in the discussion of 13 PRs instead.

Good examples:
- https://github.com/QubesOS/openqa-tests-qubesos/pull/34 (64 words): what the script mishandles, why, what the fix does, `Fixes #31`.
- https://github.com/QubesOS/openqa-tests-qubesos/pull/49 (53 words): the timeout that is too short, the systemd default it must exceed, the failing run linked.
- https://github.com/QubesOS/openqa-tests-qubesos/pull/51 (51 words): which earlier commit added a parameter and why it is no longer needed.

Closed without merge (7): three where marmarek wrote his own version in a commit and linked it (#48, #50, #54; #54 changed a file "not used on R4.3+"), three SecureDrop PRs folded into a later batch PR (#39, #41 into #44), and one AI-account PR replaced by a different fix (#59).

## 7. What reviewers ask for

marmarek is the reviewer who decides: 65 of 112 reviews and 143 inline or PR comments, and he merged all 56 merged PRs. He runs the changes himself. deeplow reviews SecureDrop PRs from his colleagues before they reach marmarek (31 reviews).
- **Show it running in openQA.** He runs the job and links the failing step: "This doesn't seem to work. See https://openqa.qubes-os.org/tests/26998" (https://github.com/QubesOS/openqa-tests-qubesos/pull/16); also #17, #22, #33.
- **Keep older releases working.** "This step is still necessary in 4.1, so it should be guarded" (https://github.com/QubesOS/openqa-tests-qubesos/pull/18); #8 asks to make an R4.0 patch conditional; #38: past jobs use the old format and "dropping old format support breaks that".
- **Use the openQA API correctly.** `assert_script_run` needs serial console output, use `script_output` inside the system under test, call `select_root_console()` before typing, tag needles properly, add timeouts and `wait_still_screen` in loops (https://github.com/QubesOS/openqa-tests-qubesos/pull/25, #17, #55).
- **Put it where it belongs.** "Please add this into `extra-files/system-tests/dom0.sls` instead." (https://github.com/QubesOS/openqa-tests-qubesos/pull/22); #54 targeted a file unused on R4.3.
- **Python tools must work against real data.** Cache repeated API calls (#3), sets lose ordering (#32), type errors found by running the script (#38).
- **Document new knobs and setups.** "Can you add that to the documentation (README?)" (https://github.com/QubesOS/openqa-tests-qubesos/pull/33); #21 asked for a stated purpose and a better file name.

Rejection signals: the maintainer replies with his own commit link, or the PR edits code that current releases no longer use.

## 8. Avoid

- Adding a test module without scheduling it in `main.pm` under the right variables, or a variable without a README line.
- Dropping a code path still needed by an older supported release or by stored past jobs.
- Typing commands into a GUI window and relying on `assert_script_run` there; it reads the serial console.
- Needles cut from an earlier screenshot without fixing their tags, or matching far more of the screen than the check needs (#25).
- Stray files (a `.pyc` reached PR #59), unrelated reformatting of Python tools.
- Long bodies: the repository norm is a sentence or three; put run links and logs in the discussion or in a fold.

## 9. Sources

- Code: `main.pm`, `lib/installedtest.pm`, `lib/serial_terminal.pm`, `tests/whonixcheck.pm`, `extra-files/system-tests/dom0.sls`, `README`, `openqa_vm_setup.md`, `needles/` at `75ca7bd`.
- Threads: PRs #3, #8, #16, #17, #18, #21, #22, #25, #32, #33, #34, #36, #38, #48, #49, #50, #51, #54, #55, #59 at https://github.com/QubesOS/openqa-tests-qubesos/pull/N.
