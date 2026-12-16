# QubesOS/qubes-core-qrexec#256: decision

Decision: **rewrite**, kind `pr-revision`. Decided on 16 Dec 2026 by the lane RESUBMIT-V3-core-qrexec, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained). Every changed line was written in this session.

## State of the PR when read

- Open, not a draft. Head `0bc12b625f909973464b3412b64ad5d166fede69` (pr_head_seen), one commit on `662cbf08`; branch `fix/qrexec-daemon-policy-pending`, base `main` (now `af105736`, one CI-only commit later). GitHub snapshot of 2026-12-16T04:07Z; the PR last changed on 12 Dec.
- No review and no comment by a person (only Codecov). Nobody asked for a change, so there is no reply.
- It closes QubesOS/qubes-issues#11331 and #11399 (both ours, `P: minor`, `pr submitted`). The issue edits queued by other lanes (RESUBMIT-ISSUES-qi-1-qubes-issues-11331, RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399) both name #256 as the fix for both.

## Why rewrite

- The posted patch was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json: original commit 780c26bf59, session "Wave 2 C Userspace Patches"). The rules no longer allow Gemini-written submitted code.
- It does much more than the two bugs need (67 changed non-test lines, 154 test lines in the fix commit): a second ident validator `validate_request_id_buf()` for a dom0-only client (a copy of agent-input validation, guide section 8, #115), `strcmp` for `strncmp`, two copies of the "already sent" log block plus a new signal log, `policy_pending_max >= 0` (in neither issue), and a `connect_daemon_socket()` hunk that changes only which line is logged.
- The commit carries a forbidden `Co-authored-by: sisyphus-dev-ai` trailer and `Fixes:` with a colon, which the builder's notifier doesn't count.
- The earlier rework (RESUBMIT-CODE-core-qrexec-w2, 15 Dec, Opus 5.5 by its notes) is not reused: its transcript is not on aws2, and it dropped #11331, which the queued issue edits contradict. Its analysis of the posted hunks matched what was found here.

## Owner note (C1.2)

1. Owner: `reap_children()` owns what happens to a pending call when its handler ends; `handle_cmdline_body_from_client()` owns the unmatched-connect error, with `buf` the received, NUL-checked ident.
2. Existing pieces reused: the killed-child idiom `128 + WTERMSIG(status)` (`libqrexec/process_io.c:212-215`, `:394-397`, `agent/qrexec-agent.c:331-334`); the existing `status != 0` branch (refuse or log "already sent", then free the slot); the `TestDaemon` fixtures, `util.wait_until`, `conn.settimeout()` (as `tests/socket/agent.py`), and the `stderr` argument shape of `TestClient.start_client()`.
3. Siblings: `connect_daemon_socket()` already ends with `QREXEC_EXIT_PROBLEM` when `qrexec-policy-exec` is killed (only its log says `waitpid: ECHILD`), which the reaper refuses; not touched.
4. Places changed: the `WIFEXITED` test in `reap_children()`; the argument of one `LOG()`; one new test; one assertion and a fixture argument.

Duplication (C3.7): `128 + WTERMSIG` 3 places on base, 4 on head (the daemon gets the idiom the library and agent use; no shared helper exists, and one for four one-line uses would be new machinery). `WIFSIGNALED(` 3 -> 4. No second validator, no second log block.

## The revision

Four commits on `main` (`af105736`):

1. `daemon: refuse a call whose policy handler was killed` (`Fixes QubesOS/qubes-issues#11399`), +4 -3.
2. `tests: check refusal after the policy handler is killed`, +29.
3. `daemon: log the ident of an unexpected service connection` (`Fixes QubesOS/qubes-issues#11331`), +1 -1.
4. `tests: check the ident logged for an unexpected connection`, +11 -4.

Two problems in one PR, one commit each: this repository's maintainer merged #164 and #138 in the same shape (one commit per issue in one PR); both issues already point at #256. Council round 1 (GPT 6.3 Astra) preferred dropping #11331; rejected with that evidence (round-1/RESPONSES.md).

Diff against `main`: posted head `3 files changed, 204 insertions(+), 25 deletions(-)` (the third file is the `.gitlab-ci.yml` change on `main` since the PR's base; against its own base `662cbf08`: `2 files changed, 201 insertions(+), 20 deletions(-)`); revision: see SUMMARY.md and the shape round.

## What stays as is

- Title tag `[bug:low]`: both need something in dom0 (a killed dom0 process; a client on the daemon's dom0-only socket).
- The wording of existing log lines; `policy_pending_max`; `connect_daemon_socket()`.

## Tracker notes (not in this PR)

- `connect_daemon_socket()` logs `waitpid: No child processes` when `qrexec-policy-exec` is killed by a signal; the call is still refused. Cosmetic, no user report.
