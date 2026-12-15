# Plan: QubesOS/qubes-core-qrexec#256 revision (author: Claude Opus 5.5)

## Problem

1. qubes-issues#11399: when a call's policy handler (the child `qrexec-daemon` forks to ask for the policy decision) is killed by a signal before it answers, the calling qube never gets an answer and keeps waiting, and the `policy_pending` slot is never freed. Cause: `reap_children()` skips a child that didn't exit normally (`if (!WIFEXITED(status)) continue;`).
2. qubes-issues#11331: for a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the error line logs `policy_pending[i].params.ident` with `i == policy_pending_max + 1`, not the ident received; with all 256 slots in use that is one past the array.

Both need something in dom0 (a killed dom0 process; a client on the daemon's dom0-only socket): `[bug:low]`, no security claim. The PR head fixes both with 67 changed non-test lines and 154 test lines; three of its four tests pass on unmodified `main` (DECISION.md).

## Options

A. Keep the code, replace only the commit message (it has a forbidden `Co-authored-by` trailer and a `Fixes:` line the notifier doesn't count). Rejected: the diff does far more than either fix (a second validator, two copies of one log block, a `policy_pending_max` change, a `connect_daemon_socket()` hunk with no visible effect), and most of its tests guard nothing.

B. One commit with both minimal fixes. Smaller history, but two unrelated changes in one commit ("Never mix different changes into one commit!").

C. Two commits in this PR, one per issue (chosen):
   - Commit 1, `Fixes QubesOS/qubes-issues#11399`: in `reap_children()`, replace the skip with the repository's own idiom for a killed child, `128 + WTERMSIG(status)` (`libqrexec/process_io.c:212-215`, `agent/qrexec-agent.c:331-334`), so the existing `status != 0` branch refuses a pending call (or logs, if the answer was already sent) and the slot is freed. +4 -3 lines. Test: in `TestDaemon`, a pending call whose handler is killed with SIGKILL gets `MSG_SERVICE_REFUSED`. The test waits until the stub policy program sleeps, kills the handler, checks the refusal, then kills the orphaned stub (no leaked processes, no fixed sleeps). About 25 lines.
   - Commit 2, `Fixes QubesOS/qubes-issues#11331`: log `buf`, the ident the client sent and that was already checked to be NUL-terminated. One line. Test: the existing `test_client_service_connect_unexpected` covers exactly this path and asserts only that nothing is forwarded. It gets one assertion that the daemon logs the ident it received, and the daemon fixture gets an optional `stderr` argument (`start_daemon()` and `start_daemon_with_agent()`, as `TestClient.start_client()` already has). On `main` the line logs an empty ident. The read past the array needs ASan and 256 pending calls, so no test reaches it; the same one-line change removes it.

D. Keep only the #11399 fix and leave #11331 to the tracker. Rejected: the PR is linked from both issues, and the second fix is one line.

## Trade-offs of C

- Two commits, one problem each, in one existing PR: C1.6 asks for one problem per PR, but splitting would be a new non-security PR, which is stopped (user, 14 Dec), and both problems are in the same daemon structure. One third of the repository's merged branches have more than one commit (repository guide, section 5).
- Extending an existing test instead of adding one: C4.3 allows it when the tested behaviour is the bug, and the commit message says so. A new test would copy its 20 setup lines.
- Logging `exited with code 137` for a SIGKILL: the existing message says "exited with code"; 128+N is the convention the repository uses elsewhere. A separate signal message (the PR head) would be a second copy of the log block.
- Dropped, each with a reason in DECISION.md: `validate_request_id_buf()`, `strcmp()`, the length check, `policy_pending_max >= 0`, the `connect_daemon_socket()` hunk.

## Verification plan

- CI image (Fedora 41, as `.gitlab-ci.yml`): `xvfb-run ./run-tests`, `TERM=dumb ./run-vim-tests`, `make -C fuzz test`, black `-l80` and pylint on `qrexec`; three arms per test (fails on `main` plus tests, passes with the commit, fails with the fix reverted).
- End to end on bare-metal Qubes OS 4.3.2 under the host lock: the same commits on `v4.3.15` (= `release4.3`), built as the dom0 RPM; a throwaway qube with an `ask` call whose handler is killed (stock waits, patched refused), an unmatched `MSG_SERVICE_CONNECT` (log line), and normal calls before and after; stock packages restored, `rpm -V` clean.

Maintainers' preference, evidence: fix the cause in the owner ("The proper solution is finding where that wrong FD is coming from", #227); no second copy of validation (#115 closed as a duplicate of the sanitizer); a test for each case the message names (#182); squash fixups but keep separate changes separate (#213, #226).

## Decision after round 1 (15 Dec)

Option D (GPT 6.3 Astra's choice, round 1): one commit, QubesOS/qubes-issues#11399 only. reap_children() logs a handler killed by a signal once and counts it as status 128 + signal, so the existing branch refuses the call and frees the slot. The #11331 one-line change goes to a tracker note (PR-256/tracker-11331/). Answers to every round-1 point: council round-1/RESPONSES.md.
