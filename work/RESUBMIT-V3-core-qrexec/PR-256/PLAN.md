# Plan: QubesOS/qubes-core-qrexec#256 rewrite (author: Claude Opus 5.5)

## Problem

1. qubes-issues#11399: if the child that `qrexec-daemon` forks to get a call's policy decision is killed by a signal before it answers, the calling qube never gets an answer and the `policy_pending` slot stays taken. Cause: `reap_children()` skips a child that didn't exit normally (`if (!WIFEXITED(status)) continue;`, `daemon/qrexec-daemon.c:822`).
2. qubes-issues#11331: for a `MSG_SERVICE_CONNECT` whose ident matches no pending call, `handle_cmdline_body_from_client()` logs `policy_pending[i].params.ident` with `i == policy_pending_max + 1` instead of the ident received (`:611`); with all 256 slots in use that reads one past the array.

Both need something in dom0 (a killed dom0 process; a client on the daemon's dom0-only socket): `[bug:low]`, no security claim. The PR head (patch by Gemini 4 Carbon, so it is rewritten here) changes 67 non-test lines and adds 154 test lines in one commit with a forbidden `Co-authored-by` trailer.

## Owner

- #11399: `reap_children()` owns what happens to a pending call when its handler ends (refuse, or log if already answered; free the slot). The repository's idiom for a killed child is `128 + WTERMSIG(status)` (`libqrexec/process_io.c:212-215` and `:394-397`, `agent/qrexec-agent.c:331-334`). With it, the existing `status != 0` branch does the rest.
- #11331: `handle_cmdline_body_from_client()`; `buf` is the ident received and is already checked to end in NUL (`:592`).

## Options

A. Keep the PR code, only split commits and fix the message. Rejected: Gemini wrote it, and it does far more than either fix: a second ident validator (`validate_request_id_buf()`, a copy of agent-input validation for a dom0-only client, which the guide's section 8 and #115 warn against), `strcmp` for `strncmp`, two copies of the "already sent" log block, `policy_pending_max >= 0` (in neither issue), and a `connect_daemon_socket()` hunk that changes only which line is logged.

B. Fix only #11399 and leave #11331 to the tracker (the 15 Dec rework's choice). Rejected: both issues name #256 as their fix (also in the issue edits now queued), maintainers labelled both `pr submitted`, and #11331's fix is one line. Dropping it leaves a known read past an array with no fix in flight, since non-security PRs are stopped.

C. Chosen: both minimal fixes, one commit each, each followed by its test commit (4 commits):
   1. `daemon: refuse a call whose policy handler was killed`: in `reap_children()`, count a killed child as `128 + WTERMSIG(status)`, as `process_io.c` does. +4 -3. `Fixes QubesOS/qubes-issues#11399`.
   2. `tests: check that a killed policy handler refuses the call`: one test in `TestDaemon`. A policy program that only waits (`exec sleep`), kill the daemon's child with SIGKILL, expect `MSG_SERVICE_REFUSED`; `agent.conn.settimeout()` bounds the wait (idiom from `tests/socket/agent.py`); the orphaned policy program is killed in cleanup. About 25 lines.
   3. `daemon: log the ident of an unexpected service connection`: log `buf`. One line. `Fixes QubesOS/qubes-issues#11331`.
   4. `tests: check the ident logged for an unexpected connection`: `start_daemon()`/`start_daemon_with_agent()` get an optional `stderr` argument (as `TestClient.start_client()` has), and the existing `test_client_service_connect_unexpected` asserts the log line names `SOCKET11`. On `main` it logs an empty ident.

## Trade-offs of C

- Two problems in one PR: C1.6 prefers one per PR, but the PR exists, both issues point to it, the changes touch the same table, and a split would be a new non-security PR, which is stopped (user, 14 Dec). One commit per problem keeps them separable for review.
- No extra "killed by signal" log line: a refused pending call logs nothing today either; an already-answered call already gets the existing line ("exited with code 137, but the response (allow) was already sent"). A separate signal message would be a second copy of that log block.
- The read past the array (256 pending calls) isn't tested: reaching it needs 256 pending children; logging `buf` removes the index access, which the log assertion covers.
- Dropped from the PR, each a non-issue here: the validator, `strcmp`, `policy_pending_max >= 0`, the `connect_daemon_socket()` hunk (a killed `qrexec-policy-exec` already ends with `QREXEC_EXIT_PROBLEM` and is refused; only its log says `waitpid: ECHILD`; tracker note).

Maintainers' preference: fix the cause in the owner (#227), no second copy of validation (#115), a test for each case the message names (#182), separate changes in separate commits (#213), tests in their own commits (user rule, 15 Dec).

## Verification

CI image (Fedora 41, as `.gitlab-ci.yml`): `./run-tests`, vim tests, fuzz, black `-l80`, pylint on each commit; three arms per test. End to end on Qubes OS 4.3.2 dom0 (`v4.3.15` plus these commits as dom0 RPM, under the host lock): a call whose handler is SIGKILLed while waiting (stock waits, patched refused), an unmatched `MSG_SERVICE_CONNECT` (log line), normal calls before and after; stock restored, `rpm -V` clean.

Text: the PR body is replaced (prose_writer.py from FACTS.md), title `daemon: fix two policy_pending bugs [bug:low]` or kept; decided in the prose step.

## Decision after round 1 (16 Dec)

Option C, against the critic's B: this repository's maintainer merged qrexec#164 and #138, each fixing two issues with one commit per issue, and both issues and the queued issue edits name #256 as the fix. Test 1 subject taken from the critic: `tests: check refusal after the policy handler is killed`. ASan suite added to the checks. Answers: council round-1/RESPONSES.md.
