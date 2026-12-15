# QubesOS/qubes-core-qrexec#256: decision

Decision: **rewrite** (shrink), as two commits, one per issue. Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from 11:3xZ through the gateway route of the same model), the writer the 15 Dec rule names while Fable 5.2 access is constrained.

## State of the PR when read (snapshot taken 15 Dec 11:00Z, identical to the 14 Dec copy)

- Open, not a draft. Title `daemon: fix policy_pending bounds and signal cleanup [bug:low]`. One commit, `0bc12b625f909973464b3412b64ad5d166fede69`, on `662cbf08`, one CI-only commit behind `main` `af105736920a`. `main` has not moved since 7 Dec.
- No review, no comment by a person. The only comment is Codecov's.
- It closes QubesOS/qubes-issues#11331 (unmatched `MSG_SERVICE_CONNECT` logs the wrong ident; with all 256 slots in use the read is past the array) and #11399 (a call waits forever when its policy handler is killed by a signal). Both issues are ours, found by code analysis. Maintainers labelled both `C: core`, `P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`. HW42 asked on #11331 for one issue per problem; that split was done on 12 Dec (#11399).
- The commit has `Co-authored-by: sisyphus-dev-ai`, which the 14 Dec rules forbid, and `Fixes: QubesOS/qubes-issues#11331` with a colon, which the builder's notifier doesn't count; #11399 has no line. So the commit has to be replaced whatever else happens.

## Owner note (C1.2, CG1)

1. Owner: `reap_children()` in `daemon/qrexec-daemon.c` holds the state of a pending call after its handler ends. It answers the qube (`MSG_SERVICE_REFUSED`) and frees the `policy_pending` slot. `handle_cmdline_body_from_client()` owns the `MSG_SERVICE_CONNECT` lookup and its error line.
2. Existing helpers: the repository already maps a killed child to `128 + WTERMSIG(status)` (`libqrexec/process_io.c:212-215`, `agent/qrexec-agent.c:331-334`). The existing `status != 0` branch of `reap_children()` already refuses a pending call and logs one whose answer was already sent. The ident the client sent is `buf`, already checked to be NUL-terminated (`qrexec-daemon.c:592`).
3. Siblings: `connect_daemon_socket()` waits for `qrexec-policy-exec`. On `main` a killed `qrexec-policy-exec` already ends the handler with `QREXEC_EXIT_PROBLEM`, which `reap_children()` refuses.
4. Places this patch will change: three lines of `reap_children()`, one argument of the log line in `handle_cmdline_body_from_client()`, one new test in `TestDaemon`, and the existing test of an unexpected `MSG_SERVICE_CONNECT` (one assertion, with an optional `stderr` argument for the daemon fixture).

## What the posted code does, and what I would write

Measured: the PR's four new tests, run on unmodified `main` in the CI image (`logs/main-256-three.log`, `logs/main-256-pending-full.log`; run as the unprivileged CI user):

| PR test | on `main` |
|---|---|
| `test_client_service_connect_invalid_ident` | passes |
| `test_policy_child_killed_after_allow` | passes |
| `test_policy_exec_grandchild_killed_by_signal` | passes |
| `test_policy_pending_full_unmatched_connect` | blocks: no refusal after the handlers are killed (stopped at the 150 s cap) |

So three of the four tests and the hunks they were written for change nothing a test can see.

- `reap_children()` (+20 -11 on the PR): it rewrites the whole branch, with two copies of the "response already sent" log line (one for a signal, one for an exit code), a separate signal log line, and `policy_pending_max > 0` changed to `>= 0`. The bug needs only that a death by signal counts as a non-zero status, the way the repository already counts it. The existing branch then refuses the call and frees the slot: +4 -3. The `>= 0` change is in neither issue. With `> 0`, a free slot 0 stays inside the loop range, and the loops skip it because its pid is 0. Dropped; a tracker note at most.
- `connect_daemon_socket()`: the hunk only changes which line is logged; the PR's own test for it passes on `main`. Dropped.
- `validate_request_id_buf()`, the length check and `strncmp()` to `strcmp()`: `buf` is NUL-terminated inside `len`, so `strncmp()` already stops where `strcmp()` would. The new check is a second copy of the validation the daemon applies to agent input (guide: avoid, #115), for a client that is a dom0 process. Dropped. The fix for #11331 is to log `buf`.
- Tests: 154 lines, four tests and a 25-line process-tree helper. Replaced by one test for #11399 (fails on `main`: no `MSG_SERVICE_REFUSED`) and one assertion in the existing test of an unexpected `MSG_SERVICE_CONNECT` (fails on `main`: the line logs an empty ident).

## Why two commits in this PR

The PR already carries both fixes, and a separate PR would be a new non-security submission, which is stopped. The two changes are separate (C1.6, "Never mix different changes into one commit!"), so each gets its own commit with its own test and `Fixes` line. One third of the repository's merged branches have more than one commit (guide section 5).

## Why a revision now is acceptable

Nobody has reviewed the PR, so no request has to be answered first and `not_before` stays empty. The PR has one commit, which the two new ones replace (one force-push). Diff against the base: before `2 files changed, 201 insertions(+), 20 deletions(-)`; the revision has to be smaller (RV3).

## What I leave alone

- The tag `[bug:low]`: only something in dom0 can kill the handler or reach the daemon's socket.
- `policy_pending_max` and the other hunks above. The `connect_daemon_socket()` log wording.
