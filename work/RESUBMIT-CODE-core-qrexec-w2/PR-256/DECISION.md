# QubesOS/qubes-core-qrexec#256: decision

Decision: **rewrite** (shrink) to one commit that fixes QubesOS/qubes-issues#11399 only. Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained), after council round 1 (GPT 6.3 Astra chose this option, D).

## State of the PR when read (GitHub snapshot of 15 Dec 13:08Z; no change since 12 Dec)

- Open, not a draft. Title `daemon: fix policy_pending bounds and signal cleanup [bug:low]`, branch `fix/qrexec-daemon-policy-pending`. One commit, `0bc12b625f909973464b3412b64ad5d166fede69`, on `662cbf08`. `main` is `af105736` (7 Dec).
- No review and no comment by a person; only Codecov.
- It closes QubesOS/qubes-issues#11331 and #11399, both ours, found by code analysis; maintainers labelled both `C: core`, `P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`. HW42 asked on #11331 for one issue per problem.
- The commit carries `Co-authored-by: sisyphus-dev-ai` (forbidden since 14 Dec) and `Fixes: QubesOS/qubes-issues#11331` with a colon, which the builder's notifier doesn't count. It has to be replaced in any case.

## Owner note (C1.2, CG1)

1. Owner: `reap_children()` in `daemon/qrexec-daemon.c` holds the state of a pending call after its handler ends: it answers the qube (`MSG_SERVICE_REFUSED`) and frees the `policy_pending` slot.
2. Existing pieces: the repository maps a killed child to `128 + WTERMSIG(status)` (`libqrexec/process_io.c:212-215`, `agent/qrexec-agent.c:331-334`); the existing `status != 0` branch already refuses a pending call and logs one whose answer was already sent; `LOG(ERROR, ...)`.
3. Siblings: `connect_daemon_socket()` ends the handler with `QREXEC_EXIT_PROBLEM` when `qrexec-policy-exec` is killed, which `reap_children()` already refuses.
4. Places changed: the `WIFEXITED` test in `reap_children()` (+7 -3), one test in `TestDaemon` and an optional `stderr` argument of the two daemon fixtures (as `TestClient.start_client()` has).

`WIFSIGNALED(status)` / `128 + WTERMSIG`: 3 places on base, 4 on the revision; the new one is the daemon's counterpart of the two existing ones, not a copy of shared logic.

## What the posted code did, and why each part goes

Measured: the PR's four tests on unmodified `main` in the CI image: three pass on `main` (`logs/main-256-three.log`), one blocks (`logs/main-256-pending-full.log`).

- `reap_children()` on the PR rewrote the branch (+20 -11) with two copies of the "response already sent" line and a separate signal line, and changed `policy_pending_max > 0` to `>= 0` (in neither issue; slot 0 is skipped by its pid anyway). Replaced by: log the signal once, count it as `128 + signal`, let the existing branch refuse or log.
- `connect_daemon_socket()`: changed only which line is logged; its test passes on `main`. Dropped.
- `validate_request_id_buf()`, a length check, `strncmp()` to `strcmp()`: a second copy of agent-input validation for a dom0-only client (guide section 8, #115). Dropped.
- #11331 (log the ident received instead of `policy_pending[i].params.ident`): a separate problem (C1.6); the one-line patch is kept in the tracker note (`PR-256/tracker-11331/`), and the PR no longer closes #11331.
- Tests: 154 lines and a process-tree helper replaced by one 29-line test (`test_policy_handler_killed`) plus the fixture argument.

## The revision

`da547745` (tree `8e880d32`), one commit, author faycalbaklouti, no trailer, `Fixes QubesOS/qubes-issues#11399` last. Diff against `main`: before `3 files changed, 204 insertions(+), 25 deletions(-)` (the posted head against `main`; `2 files changed, 201 insertions(+), 20 deletions(-)` against its own base `662cbf08`); after `2 files changed, 43 insertions(+), 6 deletions(-)` (10 changed non-test lines).

Behaviour: a handler killed by a signal logs `qrexec-policy-exec for connection <ident> killed by signal <n>`; a pending call is refused and its slot freed; for a call already answered the existing "exited with code 128+n, but the response (...) was already sent" line follows and nothing is sent. A normal deny still logs nothing in the daemon.

## Tests (CI image, Fedora 41, as `.gitlab-ci.yml` runs them)

- `test_policy_handler_killed` alone: fails on `main` plus the test after its 10 s bound (`logs/256-arm1-each.log`), passes with the revision in 0.3 s (`logs/256-rev-each.log`), fails with the fix reverted (`logs/256-arm3-each.log`).
- Full suite: 404 passed, 1 deselected (`logs/256-rev-suite.log`); ASan/UBSan daemon tests: 47 passed (`logs/256-rev-asan.log`); black, vim and fuzz tests pass; pylint gives the same two messages as on `main` (`logs/256-checks.log`, `logs/checks-main.log`).
- Deselected: `test_client_service_connect_double`, which blocks forever on `main` too when the host is loaded (its 1 s policy sleep can end before the test connects; `logs/256-arm1.log` hung on the base daemon). Pre-existing, tracker note.

## What stays as is

- `[bug:low]`: only something in dom0 can kill the handler.
- The log wording of the existing lines; `policy_pending_max`.

## Text that changes elsewhere (for the judge)

QubesOS/qubes-issues#11331 ends with "Fix: QubesOS/qubes-core-qrexec#256 (it also fixes #11399)" and #11399 with "It also covers #11331". After this revision #256 fixes only #11399, so both lines are wrong; FACTS.md lists it.
