# qubes-core-qrexec hardening: verification evidence

> **Second review pass (30 November 2026):** `qubes-core-qrexec.patch` is unchanged in the second pass and was not re-tested in it; it still applies to current upstream with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Generated 2026-11-29T22:49:55Z on the AWS lab host (Ubuntu 24.04, Ubuntu clang version 18.1.3 (1ubuntu1), Python 3.12.3, pytest 9.2.0).
Source report: `/srv/qubes-lab/reports/phase1/qrexec.md`. Raw logs: `/srv/qubes-lab/patches/logs/qrexec-*.log`.

## Commit

| Repository | Branch | Base (main) | Fix commit | Patch | Patch SHA-256 |
|---|---|---|---|---|---|
| qubes-core-qrexec | fix/security-hardening | `662cbf08f7433633470d34b5cd05676b035c609f` | `f54d351b89fc3432d31800baa9283743d3996ffe` | `/srv/qubes-lab/patches/qubes-core-qrexec.patch` (36894 bytes) | `89d6cc5ed95cbf80e4ef301ccf195fe64e56defea01f0c052319f361268c3516` |

Author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. The patch passes `git apply --check` against main; the secret regex scan of the patch is clean; `git status --porcelain` is empty.

## Finding to fix to test map

| # | Location | Fix | Regression test(s) | Pre-fix result | Post-fix |
|---|---|---|---|---|---|
| F1 | qrexec/policy/admin.py:242-251 | temp file `.<name>` (ignored by `filter_filepaths`), `os.replace`, `unlink(missing_ok=True)` in `finally` | `admin.py::test_api_replace_interrupted` (policy.Replace and policy.include.Replace, `Path.chmod` raises ENOSPC; asserts no stray file and `FilePolicy` loads) | stray `!file1.policy` / `include/!inc` left behind | PASS |
| F2 | daemon/qrexec-daemon-common.c:577-579 | `cmd ? cmd->cmdline : "(unparsed)"` | C: F2 service call with unparsed command answers 127; F2 local command with unparsed command does not crash | UBSan member access within null pointer at :579 | PASS (exit code 127 sent on vchan) |
| F3 | daemon/qrexec-daemon.c:821-823 | signaled child handled as failure: MSG_SERVICE_REFUSED if pending, slot always cleared | C: F3 signaled policy child is refused and slot freed; F3 signaled after allow frees slot | no REFUSED sent, slot keeps dead pid | PASS |
| F4 | qrexec/policy/parser.py:658-660, 1289-1293 | `DispVMTemplate.expand` skips unknown names; `Ask.evaluate` resolves `target=` like `Allow.evaluate` (unknown -> AccessDenied, @dispvm -> default template) | `parser.py::test_056/057/058_eval_ask_*` | KeyError 'no-such-vm'; ['@dispvm'] unresolved; AccessDenied not raised | PASS |
| F5 | qrexec/policy/parser.py:787-789 | loopback check compares `uuid_to_name()` of source and target | `parser.py::test_133a_execute_loopback_uuid` | AccessDenied not raised (uuid:<self> allowed) | PASS |
| F6 | libqrexec/exec.c:512-516 | removed `free(user)` | C: F6 load_service_config keeps caller's user pointer | ASan bad-free | PASS |
| F7 | daemon/qrexec-daemon.c:610-612 | log received `buf` with `%.*s` | C: F7 unknown connect ident logged from received buffer (all 256 slots in use) | UBSan index 256 out of bounds for policy_pending[256] | PASS |
| F8 | agent/qrexec-agent.c:729-730 | `sscanf(...) == 1` | C: F8 REFUSED with empty ident / with "SOCK" prefix ident | no warning, uninitialized fd closed | PASS |
| F9 | qrexec/tools/qrexec_policy_exec.py:245-247 | `parsed_args.path[2:]` | `qrexec_policy_exec.py::test_030a_just_evaluate_custom_path` | AttributeError: 'list' object has no attribute 'path' | PASS |

Control cases (policy child exiting non-zero; REFUSED with a valid SOCKET<fd> ident) pass before and after.

## C harness

`tests/regression/` (`make -C tests/regression check`): clang, `-Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=all`, libqrexec + daemon/agent sources linked against an in-memory libvchan stub. Each case runs in a forked child, so a sanitizer abort fails only that case. `-Werror` is not used for the harness itself because the F6 test must call the deprecated `load_service_config()` and `agent/qrexec-agent.c` (unchanged code) triggers clang's -Wreturn-type when `main` is renamed; every modified production file was additionally compiled with gcc and clang using the project flags plus `-Wall -Wextra -Werror` with no diagnostics.

### Pre-fix run (final tests, sources at main)
~~~
../../daemon/qrexec-daemon-common.c:579:88: runtime error: member access within null pointer of type 'const struct qrexec_parsed_command'
SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior ../../daemon/qrexec-daemon-common.c:579:88 
FAIL: F2 service call with unparsed command answers 127 (exit 1)
../../daemon/qrexec-daemon-common.c:579:88: runtime error: member access within null pointer of type 'const struct qrexec_parsed_command'
SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior ../../daemon/qrexec-daemon-common.c:579:88 
FAIL: F2 local command with unparsed command does not crash (exit 1)
FAIL: F3 signaled policy child is refused and slot freed (exit 3)
FAIL: F3 signaled policy child after allow frees slot (exit 3)
PASS: F3 failed policy child is refused (control)
../../daemon/qrexec-daemon.c:611:13: runtime error: index 256 out of bounds for type 'struct _policy_pending[256]'
SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior ../../daemon/qrexec-daemon.c:611:13 
FAIL: F7 unknown connect ident logged from received buffer (exit 1)
==92432==ERROR: AddressSanitizer: attempting free on address which was not malloc()-ed: 0x7fe30c9000d0 in thread T0
SUMMARY: AddressSanitizer: bad-free (/tmp/qrexec-pre/tests/regression/test-daemon+0xd924a) (BuildId: d1a4a046e4debff8753ea3939092d9d049426cd2) in free
FAIL: F6 load_service_config keeps caller's user pointer (exit 1)
1/7 passed
FAIL: F8 REFUSED with empty ident warns, closes nothing (exit 3)
FAIL: F8 REFUSED with SOCKET prefix ident warns, closes nothing (exit 3)
PASS: F8 REFUSED with valid ident closes socket (control)
1/3 passed
~~~

### Post-fix run (commit f54d351b89fc3432d31800baa9283743d3996ffe, exit 0)
~~~
PASS: F2 service call with unparsed command answers 127
PASS: F2 local command with unparsed command does not crash
PASS: F3 signaled policy child is refused and slot freed
PASS: F3 signaled policy child after allow frees slot
PASS: F3 failed policy child is refused (control)
PASS: F7 unknown connect ident logged from received buffer
PASS: F6 load_service_config keeps caller's user pointer
7/7 passed
PASS: F8 REFUSED with empty ident warns, closes nothing
PASS: F8 REFUSED with SOCKET prefix ident warns, closes nothing
PASS: F8 REFUSED with valid ident closes socket (control)
3/3 passed
~~~

## Python regression tests

### Pre-fix (final tests, sources at main)
~~~
qrexec/tests/policy/admin.py::test_api_replace_interrupted[policy.Replace-file1-file1.policy] FAILED [ 14%]
qrexec/tests/policy/admin.py::test_api_replace_interrupted[policy.include.Replace-inc-include/inc] FAILED [ 28%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_056_eval_ask_ignores_unknown_dispvm_template FAILED [ 42%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_057_eval_ask_resolve_dispvm_from_target FAILED [ 57%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_058_eval_ask_target_unknown FAILED [ 71%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_133a_execute_loopback_uuid FAILED [ 85%]
qrexec/tests/tools/qrexec_policy_exec.py::test_030a_just_evaluate_custom_path FAILED [100%]
E       AssertionError: assert [] == [call(policy_...e_custom0')])]
E       AssertionError: assert ['!file1.poli...'include/inc'] == ['file1.polic...'include/inc']
E       AssertionError: assert ['file1.polic...'include/inc'] == ['file1.polic...'include/inc']
E       KeyError: 'no-such-vm'
E       AssertionError: Lists differ: ['@dispvm'] != ['@dispvm:default-dvm']
E       AssertionError: AccessDenied not raised
E   AssertionError: AccessDenied not raised
E           AttributeError: 'list' object has no attribute 'path'
================== 7 failed, 136 deselected, 1 error in 0.35s ==================
~~~

### Post-fix (commit f54d351b89fc3432d31800baa9283743d3996ffe, exit 0)
~~~
qrexec/tests/policy/admin.py::test_api_replace_interrupted[policy.Replace-file1-file1.policy] PASSED [ 14%]
qrexec/tests/policy/admin.py::test_api_replace_interrupted[policy.include.Replace-inc-include/inc] PASSED [ 28%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_056_eval_ask_ignores_unknown_dispvm_template PASSED [ 42%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_057_eval_ask_resolve_dispvm_from_target PASSED [ 57%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_058_eval_ask_target_unknown PASSED [ 71%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_133a_execute_loopback_uuid PASSED [ 85%]
qrexec/tests/tools/qrexec_policy_exec.py::test_030a_just_evaluate_custom_path PASSED [100%]
====================== 7 passed, 136 deselected in 0.14s =======================
~~~

## Full existing suite (`USE_ASAN=1 ./run-tests`, socket tests enabled, under xvfb)

libvchan-socket built from upstream QubesOS/qubes-core-vchan-socket; daemon, agent and libqrexec built by run-tests with clang `-fsanitize=address,undefined`.

| Tree | Result |
|---|---|
| main `662cbf0` (baseline) | 5 failed, 399 passed, 4 warnings, 42 subtests passed in 41.38s |
| fix `f54d351` | 5 failed, 406 passed, 4 warnings, 42 subtests passed in 41.18s |

Sanitizer reports in the fixed-tree run: 0. The fixed tree adds 7 passing tests and has the same 5 failures as main:
~~~
FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_service_close_stdout_stderr_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_buffer_stdin
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_close_stdin_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_close_stdout_stderr_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_exit_before_closing_streams
~~~
All five are environmental and pre-existing: the test services run under `/bin/sh`, which is dash on this Ubuntu host, and dash rejects `read` without a variable name (`sh: 1: read: arg count`); Qubes builds use bash as /bin/sh. None of them touches a modified code path.
