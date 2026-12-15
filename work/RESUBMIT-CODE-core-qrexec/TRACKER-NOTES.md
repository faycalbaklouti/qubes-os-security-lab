# Tracker notes from the work on QubesOS/qubes-core-qrexec#263

Two things seen on the way are not part of the fix. Neither has a demonstrated security impact and nobody has reported them, so they stay in the tracker. Nothing here is queued.

## 1. A socket test of the C agent can fail with `BrokenPipeError`

What breaks: one test failed once in a pass of the full suite. The test has a race. No agent behaviour is wrong.

The test is `test_connect_socket_tcp_unexpected_host` in `qrexec/tests/socket/agent.py`.

How to see it: the agent refuses the service ("Invalid port number", exit 125) and closes the connection. The test's helper then still sends a stdin message (`agent.py:1069`). When the agent is faster than the test, that send raises `BrokenPipeError: [Errno 32] Broken pipe`.

Evidence: the failure happened once, in the project's CI image (a Fedora 45 container), on the tree with the fix. The next pass of the suite did not fail it. Run alone, the test passed 30 of 30 repeats on `main` (`af105736`) and 30 of 30 on the fix.

Logs in the proof folder:

- `logs/unit/ci-image-earlier-run.txt`
- `logs/unit/ci-image-earlier-run-run-tests-commit.log`, with the traceback
- `logs/unit/ci-image-socket-test-30-runs.txt`

Patch: none written. Either the send in the refused case tolerates a closed connection, or the test skips that send when `accept=False`.

## 2. A warning says "RemoveVM"

What breaks: nothing. The policy engine logs a warning when a rule sets `user=` for a RemoteVM. Its text ends "This is not supported in the case of RemoveVM." The word should be RemoteVM.

Where: lines 829 to 830 of `qrexec/policy/parser.py` on `main`. On `v4.3.15` it is line 827. One test asserts the same text, `test_134_execute_localvm_to_remotevm_with_user`. So a fix changes the word in both files.

Patch: none written. It is one word in two files.

## For the orchestrator, internal: two things on the shared bare-metal test machine

These are about our own lanes, not about Qubes OS. They don't go into the tracker.

- This lane's test policy file, installed at 14:26 UTC, was gone a minute later. In that minute lane EXP-U45 logged the end of its run three times in `/root/e2e/SWAP.log`, each time with `policy_equal=True`. So its cleanup probably put `/etc/qubes/policy.d` back to the snapshot from its start. This lane's first try of run 1 then ran without its policy and was discarded (`e2e/aborted/`, not published). After that the policy was installed inside the run, under `/root/e2e/LOCK`. A cleanup that restores a whole directory deletes other lanes' files. Removing only its own files would not.
- At 15:01 UTC this lane closed one dom0 prompt that another lane had left open. It was a `qubes.GpgImportKey` prompt from `e2e-exp-u45-pers`. That qube no longer existed, no process of that lane was running and its work directory was gone. The prompt kept every prompt test on that screen waiting. It was closed under `LOCK.display` and logged in `/root/e2e/SWAP.log`.

Written by Claude Fable 5.2 on 14 Dec 2026.
