# qubes-core-qrexec

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | Python, C |
| Test | `xvfb-run ./run-tests` (`USE_ASAN=1` for ASan/UBSan); `env TERM=dumb ./run-vim-tests`; `make -C fuzz test` |
| Lint | `black -l80 --check --diff qrexec`; `pylint qrexec` (shared `.lint`); C builds with `-Werror` |
| Reuse | `sanitize_message_from_agent()`, `validate_request_id()`, `validate_service_name()`, `sanitize_name()` between `/* sanitize start */` and `/* sanitize end */`; `sanitize_domain_name()` and `sanitize_service_name()` in `qrexec/utils.py`; `read_all_up_to_limit()`; the wire structs and limits in `libqrexec/qrexec.h` |
| Fixtures | `qrexec/tests/{policy,tools,socket}/` (unittest classes run by pytest); policy tests beside `qrexec/tests/policy/parser.py` |

## 1. What it is

qrexec is the RPC transport between qubes: the dom0 `qrexec-daemon` and `qrexec-client`, the in-qube `qrexec-agent` and fork server, the shared C library `libqrexec`, and the Python policy engine (`qrexec-policy-daemon`, policy parser, policy admin API, GTK confirmation prompt). Agent and daemon speak the vchan protocol defined in `libqrexec/qrexec.h`, and the daemon treats every byte from an agent as untrusted. Version 4.4.2 at the commit read (`af10573`, 7 Dec 2026).

## 2. Code style

- Languages: C (gnu11) in `libqrexec/`, `daemon/`, `agent/`, `fuzz/`; Python 3 in `qrexec/`; shell services in `qubes-rpc-*`; Vim script in `vim/`; Sphinx docs in `doc/`.
- Python is black-formatted at 80 columns: `black -l80 --check qrexec` leaves all 43 files unchanged at `af10573`, and strings are double-quoted (4860 vs 31). Don't reformat with other settings.
- pylint runs with `.pylintrc`: `max-line-length=80` (:261), tests skipped (`ignore-paths=qrexec/tests`, :12), docstrings optional (`disable=` list, :62), short names only from `good-names` (:181), `max-branches=18` (:300), `max-statements=50` (:303). pylint 4.2 gives 3 messages on main (one is a missing local import), so new messages show up.
- Typing: annotate what you add. Exceptions (`qrexec/exc.py:25-60`) and validators (`qrexec/policy/parser.py:136-161`) use `typing.Optional`/`Tuple`; 168 of 843 defs are annotated. `mypy.ini` exists but CI doesn't run mypy.
- Docstrings, when written, use Google style `Args:` / `Returns:` / `Raises:` (`qrexec/policy/parser.py:143-161`).
- Python errors: policy failures raise `AccessDenied` subclasses (`PolicySyntaxError`, `PolicyNotFound`, `RequestError`, `qrexec/exc.py`); logging goes through `logging.getLogger("policy")` (`qrexec/tools/qrexec_policy_daemon.py:318`).
- C layout: 4-space indent, no tabs (6063 space-indented lines vs 5 tab lines), `if (` with a space (846 vs 0), `/* */` comments (400 vs 132 `//`). Function braces vary (96 own-line vs 64 same-line): follow the file.
- C warnings are fatal: `-Wall -Wextra -Werror` plus `-Werror=strict-prototypes -Werror=missing-prototypes ...` (`Makefile:3`, `libqrexec/Makefile:3`, `agent/Makefile:9-13`, which adds `-Werror=vla`).
- C logging: `LOG(level, ...)`, `LOGE(level, ...)` (adds errno) and `PERROR(...)` from `libqrexec/libqrexec-utils.h:378-383`, not bare `fprintf(stderr)`. They compile to nothing in fuzz builds (:372-375).
- Untrusted input in C: receive into `untrusted_*` variables, check between `/* sanitize start */` and `/* sanitize end */`, then copy to the trusted variable (`daemon/qrexec-daemon.c:1452-1486`). Reuse `sanitize_message_from_agent()` (:1338), `validate_request_id()` (:1397), `validate_service_name()` (:1432), `sanitize_name()` (:861) and the limits in `libqrexec/qrexec.h` (`MAX_SERVICE_NAME_LEN` :42, `MAX_QREXEC_CMD_LEN` :49). A malformed agent message is logged with `LOG(ERROR, ...)` and ends the daemon with `exit(1)`.
- Untrusted input in Python: `untrusted_` names, bounded reads (`read_all_up_to_limit()`, `qrexec_policy_daemon.py:142-155`), then `sanitize_domain_name(..., True)` or `sanitize_service_name()` from `qrexec/utils.py:74-83`.
- New C and Python files start with the Qubes OS Project license banner (GPL-2.0+ in C, LGPL-2.1+ in Python), as in `daemon/qrexec-daemon.c:1-20` and `qrexec/exc.py:1-20`.

## 3. Tests and CI

- `checks:tests` (`.gitlab-ci.yml:30-36`) builds qubes-core-vchan-socket, then runs `xvfb-run ./run-tests` and `env TERM=dumb ./run-vim-tests`; gcov and Codecov run afterwards.
- `checks:fuzz` (:43-46) runs `make -C fuzz test` (OSS-Fuzz targets, `fuzz/Makefile:2`).
- `lint` (:48-51) uses the shared `.lint` job with `DIR: qrexec`: `black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec`, then `pylint-3 --ignore=artifacts qrexec`.
- Shared templates add package builds (host fc41; Fedora, Debian, Arch, Ubuntu VMs) and an openQA run; maintainers trigger extra openQA tests with `openQArun TEST=...` comments ([#258](https://github.com/QubesOS/qubes-core-qrexec/pull/258)).
- Locally: `./run-tests` builds `libqrexec`, `agent` and `daemon` with `BACKEND_VMM=socket`, then runs `python3 -m coverage run -m pytest -o 'python_files=*.py' -v qrexec/tests` (`run-tests:41`). `USE_ASAN=1 ./run-tests` uses clang with ASan and UBSan (:18). Without vchan-socket the socket tests are skipped (`SKIP_SOCKET_TESTS`, :35).
- Layout: `qrexec/tests/policy/` (parser, admin, utils), `qrexec/tests/tools/` (one module per tool), `qrexec/tests/socket/` (drives the real C daemon and agent over vchan-socket), `qrexec/tests/rpcconfirmation.py` (GTK prompt), `fuzz/`.
- Tests are mostly `unittest.TestCase` classes run by pytest (835 `self.assert*`, 249 bare asserts); numbered names `test_NNN_*` are allowed (`.pylintrc:222`) and used by 124 of 369 tests.
- A fix adds a test that fails without it: C protocol changes get a socket test, policy changes a parser or tool test, and each new branch "wants testing too" ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)). Test mocks (system info) are updated with the code ([#222](https://github.com/QubesOS/qubes-core-qrexec/pull/222)).
- Docs build on Read the Docs with `fail_on_warning: true` (`.readthedocs.yaml`).

## 4. Packaging

- Specs `rpm_spec/qubes-qrexec{,-dom0,-vm,-vim}.spec.in`, `debian/`, `archlinux/PKGBUILD.in`; `.qubesbuilder` picks what builds for host and VM.
- `version` (4.4.2) and `debian/changelog` change only in Marek's `version X.Y.Z` commits (14 of 14 since Dec 2024). RPM `%changelog` is generated (`@CHANGELOG@`). A PR never bumps them: "Please don't change the version in the PR" ([#217](https://github.com/QubesOS/qubes-core-qrexec/pull/217)); say in the description that a bump is needed.
- A new file goes into the RPM `%files` and the Debian `.install` lists; new paths or services need the SELinux policy in `selinux/` ([#141](https://github.com/QubesOS/qubes-core-qrexec/pull/141), [#194](https://github.com/QubesOS/qubes-core-qrexec/pull/194)).
- A new build dependency goes into both rpm and deb ([#214](https://github.com/QubesOS/qubes-core-qrexec/pull/214)) and into `.gitlab-ci.yml` if the tests need it ([#232](https://github.com/QubesOS/qubes-core-qrexec/pull/232)).

## 5. Commits

Window 2024-12-14..`af10573`: 136 non-merge commits, 14 version bumps, 122 others, none AI-marked.
- Subjects: median 42, p90 57, max 78 chars. 83 of 122 are capitalized imperative sentences ("Avoid ppoll timeout if there is prefix data already ready to send", `c3513ad`). 30 (25%) use `component: lowercase summary` (`tests:`, `rpm:`, `policy:`, `daemon:`, `qrexec-agent:`, `ci:`). No trailing periods, no fixup commits.
- Bodies: 65% have one; median 3 non-blank lines (p90 8), all wrapped at 72 or less. They say what was wrong and why, in plain sentences ("local_pid is not set yet there, so waitpid() waited for any child.", `e35f59e`).
- Issue references (30 of 122): `Fixes QubesOS/qubes-issues#N` for fixes (10), a bare `QubesOS/qubes-issues#N` or `Related to ...` for related work (8), `For: <url>` from ben-grande. No Signed-off-by habit.
- Granularity: 25 `origin/pr/N` merges; median 1 commit per merged branch, two thirds single-commit. Back-and-forth commits are squashed before merge.
- Authors: Marek 40, Ben Grande 31, Demi Marie Obenour 16, Simon Gaiser 9, parulin 9, fepitre 11. Outlier: 8 conventional-commit subjects (`fix(agent):`, `test(agent):`) from two outside contributors.

## 6. PR descriptions

Merged PRs by human authors created since 2023 (n=127, AI-marked and our own excluded).
- Visible words (outside code and folds): median 19, p75 50, p90 90; MEMBER authors median 15.5. 11% are empty. 0% use `<details>`, 3% headings, 10% bullets; 46% link a qubes-issue, 33% carry a `Fixes` line, 12% mention testing.
- The body is usually the commit message: 52 of 79 single-commit PRs repeat it, and 71 of 79 titles equal the commit subject. Extra lines are a dependency (`Depends on #203`, [#204](https://github.com/QubesOS/qubes-core-qrexec/pull/204)) or a short test note after `---` ([#224](https://github.com/QubesOS/qubes-core-qrexec/pull/224)).
- Examples: [#242](https://github.com/QubesOS/qubes-core-qrexec/pull/242) is the commit text plus `Fixes QubesOS/qubes-issues#9951` (60 words); [#230](https://github.com/QubesOS/qubes-core-qrexec/pull/230) adds one line of motivation, "It will help getting rid of the copy loop in qvm-run."; [#220](https://github.com/QubesOS/qubes-core-qrexec/pull/220) is two sentences and a `Fixes` line.
- Closed without merge (22 human PRs): CI-trigger or conflict branches, superseded PRs, a change that broke a working peer ([#98](https://github.com/QubesOS/qubes-core-qrexec/pull/98)), a duplicate of the existing sanitizer ([#115](https://github.com/QubesOS/qubes-core-qrexec/pull/115)), or a change with no stated reason ([#247](https://github.com/QubesOS/qubes-core-qrexec/pull/247)).
- Counterexamples: our 13 PRs plus 2 AI-marked ones: median 318 visible words, 47% headings, 40% folds.

## 7. What reviewers ask for

426 maintainer comments on other people's PRs (marmarek 367, HW42 28, DemiMarie 19, ben-grande 11).
- Fix the cause: "The proper solution is finding where that wrong FD is coming from" ([#227](https://github.com/QubesOS/qubes-core-qrexec/pull/227): changes requested, reworked, merged).
- Upgrade safety: an old agent with a new daemon, and the reverse, must keep working during an update ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182), [#141](https://github.com/QubesOS/qubes-core-qrexec/pull/141)); a behaviour that works stays, even if a peer relies on a bug ([#98](https://github.com/QubesOS/qubes-core-qrexec/pull/98), [#204](https://github.com/QubesOS/qubes-core-qrexec/pull/204)).
- Public API stays: "Please keep `policy_include_*` (as wrappers for new methods) for compatibility." ([#223](https://github.com/QubesOS/qubes-core-qrexec/pull/223)); changed exceptions keep the old base class.
- Tests for each new case ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)), a check that the warning was logged ([#210](https://github.com/QubesOS/qubes-core-qrexec/pull/210)), no leaked objects between tests ([#198](https://github.com/QubesOS/qubes-core-qrexec/pull/198)).
- Lint clean before review: "pylint and black complain" ([#200](https://github.com/QubesOS/qubes-core-qrexec/pull/200)); long lines ([#246](https://github.com/QubesOS/qubes-core-qrexec/pull/246)).
- Commit structure: "please split code movement (extracting the generic dialog to a separate file) into a separate commit" ([#213](https://github.com/QubesOS/qubes-core-qrexec/pull/213)); squash fixups ([#226](https://github.com/QubesOS/qubes-core-qrexec/pull/226)).
- Say why in the commit message ([#247](https://github.com/QubesOS/qubes-core-qrexec/pull/247)); explain user-visible behaviour changes ([#171](https://github.com/QubesOS/qubes-core-qrexec/pull/171)).
- No heavy dependency in a fast-start tool: "No, I won't accept qrexec-client linked with libsystemd." ([#232](https://github.com/QubesOS/qubes-core-qrexec/pull/232)).
- C strings: bound copies by the target size, prefer `asprintf()` ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)). Errors go to stderr, stdout stays for data ([#229](https://github.com/QubesOS/qubes-core-qrexec/pull/229)).
- Docs follow user-visible policy changes ([#134](https://github.com/QubesOS/qubes-core-qrexec/pull/134), [#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)).

## 8. Avoid

- Changing wire structs, message checks or `QREXEC_PROTOCOL_VERSION` without negotiation for mixed old/new daemon and agent ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)).
- A second copy of validation logic next to `sanitize_message_from_agent()` ([#115](https://github.com/QubesOS/qubes-core-qrexec/pull/115)); a caller-side check that hides a missing error path ([#227](https://github.com/QubesOS/qubes-core-qrexec/pull/227)).
- Bumping `version` or `debian/changelog` ([#217](https://github.com/QubesOS/qubes-core-qrexec/pull/217)); reformatting untouched code.
- `breakpoint()`, workarounds around `__eq__`, or `assert` used for input checks ([#135](https://github.com/QubesOS/qubes-core-qrexec/pull/135)).
- Linking new libraries into `qrexec-client` or the agent ([#232](https://github.com/QubesOS/qubes-core-qrexec/pull/232)).
- Long PR bodies with headings, bullet lists of commands run, or a retold investigation (the counterexample profile above).

## 9. Sources

- Commit read: `af105736920a` (main, 7 Dec 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.

