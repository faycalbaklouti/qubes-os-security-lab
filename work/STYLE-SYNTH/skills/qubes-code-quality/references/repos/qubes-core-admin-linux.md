# qubes-core-admin-linux

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Python, C |
| Test | `PYTHONPATH=~/core-admin-client ./run-tests.sh` (pytest on `vmupdate/tests`) |
| Lint | `black -l80 --check --diff vmupdate`; `pylint-3 vmupdate`; `mypy --install-types --non-interactive --ignore-missing-imports vmupdate` |
| Reuse | `QubeConnection._limited_lines()` and `_read_limited()` with `MAX_LINE_BYTES`, `MAX_OUTPUT_LINES`, `MAX_OUTPUT_BYTES`; `ProcessResult.sanitize_output`; `vm.run_with_args()` and `qubesadmin.utils.encode_for_vmexec()`; libqubes-rpc-filecopy (`set_size_limit()`) in C |
| Fixtures | `vmupdate/tests/conftest.py` (`TestApp`, `TestVM`, `generate_vm_variations`, `test_qapp`) with `@patch` |

## 1. What it is

The dom0 side of Qubes updates and dom0 system glue: `qubes-dom0-update` and `qubes-receive-updates` (dom0 updates fetched through the UpdateVM), the `qubes-vm-update` updater (`vmupdate/`, Python, whose `vmupdate/agent/` part is copied into each qube and run there), `qvm-copy-to-vm`/`qfile-dom0-agent` (C), dracut modules for dom0's initramfs, udev rules, presets and `uki-generate`. Everything here runs in dom0 or handles data coming into dom0 from a qube, so mistakes affect every installation.

## 2. Code style

Read at `f2120f6` (main, 8 Dec 2026).

- **Python (`vmupdate/`, `uki-generate`).** black at 80 columns is enforced in CI (`.gitlab-ci.yml:9-13` extends the shared `.lint` job with `DIR: vmupdate`; `common.yml` sets `BLACK_ARGS: -l80`). Black is applied only to `vmupdate/`; `dom0-updates/qubes-receive-updates` predates it and mostly uses single quotes, so match the file you are in. Double quotes, type hints on new functions (`vmupdate/qube_connection.py:384`, `def _limited_lines(cls, untrusted_stream: IO[bytes]) -> Iterator[bytes]:`), dataclasses for constants (`vmupdate/agent/source/common/exit_codes.py`, class `EXIT`). ben-grande asks for "typing hints to all functions" ([#213](https://github.com/QubesOS/qubes-core-admin-linux/pull/213)).
- **pylint** uses `.pylintrc`, which disables `line-too-long`, `invalid-name`, the docstring checks and the `too-many-*` checks (`.pylintrc:5-28`). marmarek wants that list to shrink, not grow ([#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215)), so don't add disables.
- **Logging**: `self.log.info("Running update agent for %s", self.qube.name)` with %-style arguments, never pre-formatted text (`vmupdate/update_manager.py:479`). A raw log string as the first argument was rejected because it is parsed for placeholders ([#103](https://github.com/QubesOS/qubes-core-admin-linux/pull/103)).
- **Exit codes** come from `EXIT` (`exit_codes.py`); a new outcome gets a named constant there, and a failure must not be reported as "no updates" ([#200](https://github.com/QubesOS/qubes-core-admin-linux/pull/200)).
- **Agent code runs inside the qube.** `vmupdate/agent/source/*` imports as `source.common...` (`vmupdate/agent/source/dnf/dnf_cli.py:30-32`) and may use only the standard library and the distribution's package-manager bindings. A dom0 `Requires:` does not help there: "The code in vmupdate/agent directory is copied into VM and run there" ([#152](https://github.com/QubesOS/qubes-core-admin-linux/pull/152)). It must work in Fedora, Debian, Arch and minimal templates.
- **Input from qubes.** Output of a qube is `untrusted_*` until it passes the existing helpers: `QubeConnection._limited_lines()` and `_read_limited()` with the caps `MAX_LINE_BYTES`, `MAX_OUTPUT_LINES`, `MAX_OUTPUT_BYTES` (`vmupdate/qube_connection.py:59-62`, `:384-418`), then `ProcessResult.from_untrusted_out_err()` and `ProcessResult.sanitize_output()` (`vmupdate/agent/source/common/process_result.py:62`, `:86`). Package files from the UpdateVM land in a `.UNTRUSTED` temp dir and are allow-listed by `package_regex` before use (`dom0-updates/qubes-receive-updates:41`, `:84-92`). When output trips the sanitizer, extend `sanitize_output` rather than un-breaking output elsewhere ([#211](https://github.com/QubesOS/qubes-core-admin-linux/pull/211)).
- **Running things in qubes**: use the Admin API (`vm.run_with_args()`, `qubes.VMExec` with `qubesadmin.utils.encode_for_vmexec()`), `subprocess` with an argument list, never `os.system` or `shell=True` ([#103](https://github.com/QubesOS/qubes-core-admin-linux/pull/103)). Reuse `vmupdate.shutdown_domains()` and the qubesadmin events helpers for waiting ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208), [#111](https://github.com/QubesOS/qubes-core-admin-linux/pull/111)).
- **C (`dom0-updates/qfile-dom0-unpacker.c`, `file-copy-vm/qfile-dom0-agent.c`)**: 4-space indent, built with `-Wall -Wextra -Werror` (`dom0-updates/Makefile:2`, `file-copy-vm/Makefile:1`). File transfer goes through libqubes-rpc-filecopy (`set_size_limit()`, `do_unpack_ext()`, `qfile-dom0-unpacker.c:115`, `:144`) and `qubes/pure.h`; new parsing helpers belong in `pure.c`/`pure.h` in qubes-linux-utils ([#209](https://github.com/QubesOS/qubes-core-admin-linux/pull/209)). Parse numbers with `strtoul` plus `errno` and end-pointer checks, not `atoi` ([#69](https://github.com/QubesOS/qubes-core-admin-linux/pull/69)).
- **Shell (`dom0-updates/qubes-dom0-update`, dracut, `system-config`)**: bash, 4-space indent, `case` for option parsing, no `set -e` in `qubes-dom0-update` because it inspects `$?` on purpose ([#91](https://github.com/QubesOS/qubes-core-admin-linux/pull/91)). Use dracut's own helpers (`getargbool`, `inst_multiple`) in modules ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)). No shellcheck job runs here.
- **New files** carry the GPL header with a copyright line like their neighbours (`vmupdate/tests/conftest.py:1-20`); ben-grande flagged a shortened one ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208)).

## 3. Tests and CI

CI (`.gitlab-ci.yml`, r4.3 templates plus `common.yml`):

    black -l80 -v --diff --color --check --extend-exclude artifacts/ vmupdate
    pylint-3 --ignore=artifacts vmupdate
    mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml vmupdate
    git clone https://github.com/QubesOS/qubes-core-admin-client ~/core-admin-client
    PYTHONPATH=~/core-admin-client ./run-tests.sh     # python3 -m coverage run -m pytest -vv vmupdate/tests

plus RPM builds for dom0 (r4.3 host build, install and reproducibility jobs) and a codecov upload (`ci/codecov-wrapper`).

Checked on `f2120f6`: black leaves 44 files unchanged, pylint 4.2.0 rates 10.00/10, `./run-tests.sh` passes 45 tests. mypy 2.4.1 from PyPI reports one existing error (`vmupdate/update_manager.py:250`); CI installs Fedora's `python3-mypy`, so compare a red mypy job against `main` before blaming your change.

Tests are pytest functions in `vmupdate/tests/test_*.py` with `@patch` decorators and the fixtures from `vmupdate/tests/conftest.py` (`TestApp`, `TestVM`, `generate_vm_variations`, `test_qapp`), for example `vmupdate/tests/test_vmupdate.py:35-39`. A behaviour change in the updater updates or adds a test there ([#196](https://github.com/QubesOS/qubes-core-admin-linux/pull/196)). Integration tests for updates live in qubes-core-admin (`qubes/tests/integ/vm_update.py`) and run in openQA, which marmarek triggers with `openQArun ...` comments and reports from ([#191](https://github.com/QubesOS/qubes-core-admin-linux/pull/191), [#90](https://github.com/QubesOS/qubes-core-admin-linux/pull/90)). Shell, C, dracut and udev changes have no unit tests: test them on a real dom0, including the paths in section 7.

## 4. Packaging

- One RPM spec for dom0: `rpm_spec/core-dom0-linux.spec.in` (`.qubesbuilder`: host rpm only). The spec runs `make install` (`spec.in:106`); the Python package is installed by `setup.py install --record=INSTALLED_FILES` (`Makefile:11`) and listed through `%files -f INSTALLED_FILES` (`spec.in:283`); every other file is installed by the `Makefile` and listed explicitly in `%files`.
- A new script, rule or config file goes into the `Makefile` and the spec `%files` in the same commit ("please add this script to packaging, makefile etc.", [#131](https://github.com/QubesOS/qubes-core-admin-linux/pull/131); [#101](https://github.com/QubesOS/qubes-core-admin-linux/pull/101)). Packaged configs go under `/usr`, not `/etc` ([#140](https://github.com/QubesOS/qubes-core-admin-linux/pull/140)); drop-ins follow the target's naming convention (`20-qubes-dom0.conf`, [#202](https://github.com/QubesOS/qubes-core-admin-linux/pull/202)). Optional hardware packages are never pulled in as dependencies ([#57](https://github.com/QubesOS/qubes-core-admin-linux/pull/57)).
- Versions and changelogs belong to the maintainer: all 19 `version` commits since Dec 2024 are marmarek's `version X.Y.Z`, and `%changelog` is `@CHANGELOG@`, generated from commit subjects at build time (`spec.in:363-364`). A PR never touches `version` or the changelog, and its commit subjects end up in the changelog.

## 5. Commits

`git log --since=2024-12-14 --no-merges`: 116 commits, 104 after leaving out 7 AI-generated ones (hippalectryon) and 5 that came from AI-disclosed or AI-generated PRs. Authors: marmarek 47, Piotr Bartman-Szwarc 21, Ben Grande 6, Ali Mirjamali 5, then 15 people with 1-3.

| Measure | Value |
|---|---|
| Subject length, median / p90 / max | 37 / 60 / 121 characters (1 over 72) |
| `component: summary` prefix | 57 % (59), of which `vmupdate:` 47; also `dom0-update:`, `qubes-receive-updates:`, `dracut:`, `tests:`, `ci:` |
| First word after the prefix | lowercase 49, capitalised 10 (`vmupdate: don't fail if apt lock file doesn't exist`) |
| Unprefixed subjects | 24 capitalised, 21 lowercase; imperative (`Disable systemd-homed-activate too`) |
| Final period | 2 of 104 |
| Body present | 40 %; 2 prose lines median, 8 at p90; wrapped near 72 (median longest line 71) |
| Issue reference | 21 % of commits: `Fixes QubesOS/qubes-issues#N` 10, bare `QubesOS/qubes-issues#N` 8 (related, not closing), `For: <issue URL>` (ben) |
| Size | 1 file and 9 changed lines median; p90 105 lines |
| Signed (OpenPGP) | 98 of 104; `Signed-off-by:` only 3 |
| fixup!/squash! commits on main | 0 |

marmarek merges every PR himself as `Merge remote-tracking branch 'origin/pr/N'` (28 of 30 merges, all signed; all 162 merged PRs in the dataset). Asked for in review: the issue link in the commit message ([#165](https://github.com/QubesOS/qubes-core-admin-linux/pull/165)), `For:` when the commit should not close the issue ([#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215)), squashed fixups ([#237](https://github.com/QubesOS/qubes-core-admin-linux/pull/237), [#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)), no merge commits from `main` in a PR ([#71](https://github.com/QubesOS/qubes-core-admin-linux/pull/71)). A body states the cause and why the change is safe, as in `576fa4f` "dom0-update: don't fail if there is nothing to install". `Fixes: <sha> ("subject")` is used for follow-up fixes ([#175](https://github.com/QubesOS/qubes-core-admin-linux/pull/175)). GitHub closes whatever a `Fixes` or `Closes` line points at when the commit lands on a default branch, even from another repository; that closed [#162](https://github.com/QubesOS/qubes-core-admin-linux/pull/162) and [#213](https://github.com/QubesOS/qubes-core-admin-linux/pull/213) by accident.

## 6. PR descriptions

Dataset: 200 most recently updated PRs (Apr 2019 to Dec 2026), 152 merged ones by humans after leaving out bots, our 5 PRs and 14 AI-generated or AI-disclosed PRs.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 152 | 17 | 38 | 62 |
| Created since 14 Dec 2024 | 47 | 33 | 61 | 97 |
| By the core team | 107 | 17 | 34 | 56 |
| By other contributors | 45 | 17 | 42 | 77 |

None of the 152 has a code block or a `<details>` fold, 2 have headings (both 2026 contributor PRs), 10 have lists, 87 reference an issue (39 with a closing keyword) and 3 mention testing. A one-commit PR usually repeats the commit message: what was wrong, the fix, one limitation, then the issue line. Our 5 open PRs here have a median of 601 visible words and 4 carry folds.

Examples: [#210](https://github.com/QubesOS/qubes-core-admin-linux/pull/210) (marmarek, 32 words): the behaviour change, then the reason, "This usually means the requested package is already installed.", then `Fixes QubesOS/qubes-issues#10316`. [#179](https://github.com/QubesOS/qubes-core-admin-linux/pull/179) (contributor, 51 words): current behaviour and its cost, then "Instead, send a USR1 signal to the meminfo-writer process to change the memory immediately". [#174](https://github.com/QubesOS/qubes-core-admin-linux/pull/174) (marmarek, 66 words): names the remaining limitation, "It's not perfect - there is still a window where another apt-get instance can start".

Closed without merge (15 human PRs, median 30 words) did not differ in length; they differed in the change: it hid a symptom ([#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201)), changed behaviour other flows rely on ([#218](https://github.com/QubesOS/qubes-core-admin-linux/pull/218)), targeted an unsupported setup ([#158](https://github.com/QubesOS/qubes-core-admin-linux/pull/158)), was a design the maintainer refused on safety grounds ([#243](https://github.com/QubesOS/qubes-core-admin-linux/pull/243)), duplicated or was superseded ([#155](https://github.com/QubesOS/qubes-core-admin-linux/pull/155), [#209](https://github.com/QubesOS/qubes-core-admin-linux/pull/209)), or went stale while broken in openQA ([#91](https://github.com/QubesOS/qubes-core-admin-linux/pull/91)).

## 7. What reviewers ask for

Reviewers, by reviews and comments in the dataset: marmarek (294), ben-grande (82), DemiMarie (54), piotrbartman (18), fepitre (12).

- **Use the helper that exists**: `vmupdate.shutdown_domains()`, `ProcessResult.sanitize_output`, `find_executable()`, `pure.c` helpers, dracut's `getargbool`, the shared CI `.lint` job. "Use `vmupdate.shutdown_domains()` instead." ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208), [#211](https://github.com/QubesOS/qubes-core-admin-linux/pull/211), [#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215))
- **Don't break other callers and setups**: salt, the GUI updater, `--check-only` as a normal user, KDE (`zenity or kdialog`), `qvm-start --cdrom`, no-hostonly and UKI initramfs. "`--check-only` doesn't require root, and now it will fail." ([#161](https://github.com/QubesOS/qubes-core-admin-linux/pull/161), [#191](https://github.com/QubesOS/qubes-core-admin-linux/pull/191), [#193](https://github.com/QubesOS/qubes-core-admin-linux/pull/193))
- **Fix the cause**: "Passing this option will only hide the symptom, but not solve the actual issue." ([#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201), [#218](https://github.com/QubesOS/qubes-core-admin-linux/pull/218))
- **Error handling**: report failures as failures, catch specific exceptions (`QubesDaemonAccessError`), give a clear message instead of a traceback. "This exception is too broad." ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208), [#200](https://github.com/QubesOS/qubes-core-admin-linux/pull/200), [#131](https://github.com/QubesOS/qubes-core-admin-linux/pull/131))
- **Input and privilege**: keep limits on untrusted names, root-only paths for files run as root, no shell. "The arbitrary limit there is to limit risk of running into some corner case." ([#198](https://github.com/QubesOS/qubes-core-admin-linux/pull/198), [#103](https://github.com/QubesOS/qubes-core-admin-linux/pull/103), [#69](https://github.com/QubesOS/qubes-core-admin-linux/pull/69))
- **Typing and lint green**: "See CI logs, it wants `black -l80`" ([#216](https://github.com/QubesOS/qubes-core-admin-linux/pull/216), [#213](https://github.com/QubesOS/qubes-core-admin-linux/pull/213)); don't change signatures a library calls just to please mypy ([#219](https://github.com/QubesOS/qubes-core-admin-linux/pull/219)).
- **Names that explain themselves**: options and attributes (`--keep-new-on-failure`, `cloned_qube`, `allowlist`). "Why `n` (it's really not more descriptive than `progress`)" ([#219](https://github.com/QubesOS/qubes-core-admin-linux/pull/219), [#213](https://github.com/QubesOS/qubes-core-admin-linux/pull/213), [#107](https://github.com/QubesOS/qubes-core-admin-linux/pull/107))
- **Scope**: "Please don't change the default, this PR isn't a place for that." ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85))
- **Packaging**: new files in the Makefile and `%files`, configs under `/usr` ([#131](https://github.com/QubesOS/qubes-core-admin-linux/pull/131), [#140](https://github.com/QubesOS/qubes-core-admin-linux/pull/140)).
- **Process**: green CI before asking for review, no pinging maintainers, upstream fixes go upstream (pyalpm). "Please wait for CI to complete before asking for review." ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208), [#139](https://github.com/QubesOS/qubes-core-admin-linux/pull/139))
- **AI use must be disclosed** ([#209](https://github.com/QubesOS/qubes-core-admin-linux/pull/209)); merged contributors do it in one line saying what the tool did ([#230](https://github.com/QubesOS/qubes-core-admin-linux/pull/230)).

Rejection signals: "Strong NACK" on making qube disks easier to attach ([#243](https://github.com/QubesOS/qubes-core-admin-linux/pull/243)), a maintainer proposing a different design ([#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), [#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255), both ours), openQA failures left unanswered, conflicts that sit for months.

## 8. Avoid

- Reformatting or re-typing code outside your change; the black and mypy baselines were their own PRs ([#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215), [#219](https://github.com/QubesOS/qubes-core-admin-linux/pull/219)).
- New dependencies for `vmupdate/agent/` code, `sudo` inside the agent, or paths a normal user can write that root later executes ([#103](https://github.com/QubesOS/qubes-core-admin-linux/pull/103), [#152](https://github.com/QubesOS/qubes-core-admin-linux/pull/152)).
- `set -e` or `pipefail` added to `qubes-dom0-update`; `--` required on tools that take no options ([#131](https://github.com/QubesOS/qubes-core-admin-linux/pull/131)).
- Running `qvm-*` tools from udev rules ([#243](https://github.com/QubesOS/qubes-core-admin-linux/pull/243)).
- Bumping `version`, editing the changelog, merge commits from `main`, `Fixes` lines for issues the commit doesn't close.
- Descriptions that retell the diff, headings and section templates (no merged human PR has a fold or code block; the user keeps our folds, so keep the visible text at the repo's size).

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-core-admin-linux at `f2120f69f8fa906698d994c68880c48a2ee87ddd`; shared CI at QubesOS/qubes-continuous-integration `47b178b` (`common.yml`, `r4.3/gitlab-*.yml`).
- Lint and test runs on `f2120f6`: black 26.12.0, pylint 4.2.0, mypy 2.4.1, pytest via `./run-tests.sh` (45 passed).
