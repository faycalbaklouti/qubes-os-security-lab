# qubes-core-qrexec: first-pass test evidence

The first-pass qrexec hardening patch was tested on 29 November 2026. It fixes nine findings in the policy tools, the daemon in dom0 and the agent in qubes. A sanitizer harness and Python regression tests ran on the lab host, not on a running Qubes OS system.

## Patch status

[`qubes-core-qrexec.patch`](qubes-core-qrexec.patch) was neither changed nor retested in the second review pass on 30 November 2026. It still applied to upstream with `git am` on 30 November 2026 ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)). The fixes for F3 and F7 were later sent as [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), which is open. The other findings are not among the pull requests listed in [docs/submissions.md](../docs/submissions.md) on 18 December 2026.

## What was tested

The run was generated at 2026-11-29T22:49:55Z on the lab host: Ubuntu 24.04, Ubuntu clang version 18.1.3 (1ubuntu1), Python 3.12.3 and pytest 9.2.0. The findings are from the first-pass [source report](../audit/phase1/qrexec.md). The raw logs, `qrexec-*.log`, stayed on the lab host and are not in this repository.

The fix is commit `f54d351b89fc3432d31800baa9283743d3996ffe` on the branch `fix/security-hardening` of qubes-core-qrexec. Its base is `main` at `662cbf08f7433633470d34b5cd05676b035c609f`. The patch has 36894 bytes and the SHA-256 `89d6cc5ed95cbf80e4ef301ccf195fe64e56defea01f0c052319f361268c3516`.

The author is `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. The patch passes `git apply --check` against `main`. The secret regex scan found nothing, and `git status --porcelain` is empty.

## Each finding

### F1: interrupted policy replace

In `qrexec/policy/admin.py:242-251`. Fix: temp file `.<name>` (ignored by `filter_filepaths`), `os.replace`, `unlink(missing_ok=True)` in `finally`. Regression tests: `admin.py::test_api_replace_interrupted` (policy.Replace and policy.include.Replace, `Path.chmod` raises ENOSPC; asserts no stray file and `FilePolicy` loads). Before the fix: stray `!file1.policy` / `include/!inc` left behind. After the fix: PASS.
### F2: unparsed command in a service call

In `daemon/qrexec-daemon-common.c:577-579`. Fix: `cmd ? cmd->cmdline : "(unparsed)"`. Regression tests: C: F2 service call with unparsed command answers 127; F2 local command with unparsed command does not crash. Before the fix: UBSan member access within null pointer at :579. After the fix: PASS (exit code 127 sent on vchan).
### F3: policy child killed by a signal

In `daemon/qrexec-daemon.c:821-823`. Fix: signaled child handled as failure: MSG_SERVICE_REFUSED if pending, slot always cleared. Regression tests: C: F3 signaled policy child is refused and slot freed; F3 signaled after allow frees slot. Before the fix: no REFUSED sent, slot keeps dead pid. After the fix: PASS. See [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256).
### F4: unknown targets in `ask` rules

In `qrexec/policy/parser.py:658-660, 1289-1293`. Fix: `DispVMTemplate.expand` skips unknown names; `Ask.evaluate` resolves `target=` like `Allow.evaluate` (unknown -> AccessDenied, @dispvm -> default template). Regression tests: `parser.py::test_056/057/058_eval_ask_*`. Before the fix: KeyError 'no-such-vm'; ['@dispvm'] unresolved; AccessDenied not raised. After the fix: PASS.
### F5: loopback check by UUID

In `qrexec/policy/parser.py:787-789`. Fix: loopback check compares `uuid_to_name()` of source and target. Regression tests: `parser.py::test_133a_execute_loopback_uuid`. Before the fix: AccessDenied not raised (uuid:<self> allowed). After the fix: PASS.
### F6: freed user name in `load_service_config`

In `libqrexec/exec.c:512-516`. Fix: removed `free(user)`. Regression tests: C: F6 load_service_config keeps caller's user pointer. Before the fix: ASan bad-free. After the fix: PASS.
### F7: log of an unknown connect ident

In `daemon/qrexec-daemon.c:610-612`. Fix: log received `buf` with `%.*s`. Regression tests: C: F7 unknown connect ident logged from received buffer (all 256 slots in use). Before the fix: UBSan index 256 out of bounds for policy_pending[256]. After the fix: PASS.
### F8: REFUSED message parsing in the agent

In `agent/qrexec-agent.c:729-730`. Fix: `sscanf(...) == 1`. Regression tests: C: F8 REFUSED with empty ident / with "SOCK" prefix ident. Before the fix: no warning, uninitialized fd closed. After the fix: PASS.
### F9: `--path` in `qrexec-policy-exec`

In `qrexec/tools/qrexec_policy_exec.py:245-247`. Fix: `parsed_args.path[2:]`. Regression tests: `qrexec_policy_exec.py::test_030a_just_evaluate_custom_path`. Before the fix: AttributeError: 'list' object has no attribute 'path'. After the fix: PASS.

The control cases pass before and after: a policy child that exits non-zero, and a REFUSED message with a valid `SOCKET<fd>` ident.

## C harness

`tests/regression/` (`make -C tests/regression check`) builds with clang and `-Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=all`. It links libqrexec and the daemon and agent sources against an in-memory libvchan stub. Each case runs in a forked child, so a sanitizer abort fails only that case.

The harness omits `-Werror`: The F6 test must call the deprecated `load_service_config()`, and `agent/qrexec-agent.c` (unchanged code) triggers the clang warning `-Wreturn-type` when `main` is renamed. Every changed production file was also compiled with gcc and clang, using the project flags plus `-Wall -Wextra -Werror`, with no diagnostics.

<details>
<summary>Before the fix: final tests against main</summary>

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

</details>

<details>
<summary>After the fix: commit f54d351b89fc3432d31800baa9283743d3996ffe, exit 0</summary>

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

</details>

## Python regression tests

<details>
<summary>Before the fix: final tests against main</summary>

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

</details>

<details>
<summary>After the fix: commit f54d351b89fc3432d31800baa9283743d3996ffe, exit 0</summary>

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

</details>

## Full existing suite

The suite ran as `USE_ASAN=1 ./run-tests`, with the socket tests enabled, under xvfb. libvchan-socket was built from upstream QubesOS/qubes-core-vchan-socket, and `run-tests` built the daemon, the agent and libqrexec with clang `-fsanitize=address,undefined`.

| Tree | Result |
|---|---|
| `main` `662cbf0` (baseline) | 5 failed, 399 passed, 4 warnings, 42 subtests passed in 41.38s |
| fix `f54d351` | 5 failed, 406 passed, 4 warnings, 42 subtests passed in 41.18s |

The patched run had 0 sanitizer reports, 7 more passing tests and the same 5 failures as `main`:

~~~
FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_service_close_stdout_stderr_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_buffer_stdin
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_close_stdin_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_close_stdout_stderr_early
FAILED qrexec/tests/socket/agent.py::TestAgentStreams::test_exit_before_closing_streams
~~~

All five are pre-existing environment failures. The test services run under `/bin/sh`, which is dash on this Ubuntu host, and dash rejects `read` without a variable name (`sh: 1: read: arg count`). Qubes builds use bash as `/bin/sh`. None of the five touches a changed code path.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
