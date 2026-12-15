# QubesOS/qubes-core-qrexec#261: decision

Decision: **rewrite** (shrink). Convert only the five calls that move a variable-length control message; drop the `txrx-vchan.c` change and the type and whitespace edits; one test per converted call. The mixed-version effect is measured live, stated in the commit message and put to the maintainers, not used as a reason to hold the PR. Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained), after council round 1 (GPT 6.3 Astra and Gemini 4 Neon chose this option; Astra would hold it if the target loses qrexec, see below).

## State of the PR when read (GitHub snapshot of 15 Dec 13:08Z; no change since 12 Dec)

- Open, not a draft. Title `daemon, agent: chunk control-vchan payloads over 4 KiB [bug:low]`, branch `fix/chunk-large-ctrl-vchan`. One commit, `2e2737bfd4ae4710965fa8c5e1c3bc86b9fa3786`, on `main` `af105736`. No review, no comment by a person; only Codecov. It closes QubesOS/qubes-issues#11377 (ours, from code analysis; maintainers labelled it `C: core`, `P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`).

## The bug

The control vchan has 4096-byte rings (`agent/qrexec-agent.c:411`), while a service name with its argument may be up to 65000 bytes and an exec payload up to 65535. A single `libvchan_recv()`/`libvchan_send()` larger than the ring fails on libvchan-xen and waits forever on libvchan-socket. Since `dbc3ac84` (an outside contributor's merged fix, in 4.3.15) the agent sends a long request in parts; the daemon still reads it in one call, fails and exits, so the calling qube has no qrexec until it restarts (shown live on 12 Dec on stock 4.3.15). Marek raised the argument limit of `policy.RegisterArgument` to 65000 in `662cbf0` ("The argument can be a lot longer nowadays"). Availability only: `[bug:low]`.

## Owner note (C1.2, CG1)

1. Owners: `handle_message_from_agent()` (reads the `MSG_TRIGGER_SERVICE3`/`4` parameters), `handle_cmdline_body_from_client()` (forwards the command line to the agent), the agent's `handle_server_exec_request_init()` (reads it).
2. Existing helpers: `read_vchan_all()`/`write_vchan_all()` in `libqrexec/txrx-vchan.c`, which `dbc3ac84` used for the agent's send while leaving the 8-byte header on `libvchan_send()`.
3. Siblings: fixed-size messages and headers fit the ring and stay as they are, as do the 8-byte `params` and the dom0-configured default user name.
4. Places changed: two reads in `handle_message_from_agent()`, the two command-line sends in `handle_cmdline_body_from_client()`, one read in `handle_server_exec_request_init()`; four daemon tests, one agent test.

## What the posted code did, and why each part goes

- Eight converted calls; three of them carry fixed or short data (the header, `params`, the default user). Only the five variable-length ones stay.
- `txrx-vchan.c`: `ret <= 0` and a cast. Blocking reads and writes return at least one byte or -1 on both backends, so this has no effect here (C3.3). Dropped.
- `int send_len` to `size_t` and whitespace around operators: no effect. Dropped.
- Tests: one daemon test for four cases (it blocked at the first case on `main`, so it proved nothing for the other three), with a `set_policy_params(1, 0)` that made the stub sleep and answer allow, and an agent test named "max size" that sends 12,000 bytes. Replaced by one test per daemon call (the stub denies immediately, the v3 case checks the policy parameters, the two user branches share one helper) and `test_large_exec_cmdline`.

## Mixed versions (guide section 7)

A qube's agent comes from its template, dom0's daemon from dom0. With only dom0 updated, a long call no longer makes the caller's daemon exit; it reaches the target, and an agent that still reads the command line in one piece fails there. Calls whose control messages fit in 4 KiB behave as before in every combination. Not held for it because no small change avoids it (both agents announce protocol 4; libvchan has no ring-size query; a protocol bump without negotiation is on the guide's avoid list, #182), the maintainers want long arguments, and the posted head has the same effect. The live run measures it; FACTS.md states the result and asks the maintainers how they want such requests handled for old agents. Also stated as a limit: if dom0 sends a command line over 4 KiB to a qube while that qube's agent sends it a request over 4 KiB, both write loops wait for each other.

## The revision

`4a3745e7` (tree `9ad9ab15`), one commit, author faycalbaklouti, no trailer, `Fixes QubesOS/qubes-issues#11377` last. Diff against `main`: before `5 files changed, 75 insertions(+), 16 deletions(-)`; after `4 files changed, 66 insertions(+), 7 deletions(-)` (13 changed non-test lines; tests 60 lines).

## Tests (CI image, Fedora 41)

- Each new test alone with a 30 s cap: all five block on `main` plus the tests and with the fix reverted (the daemon or agent is still reading when the test ends, and the fixture waits for it), all five pass with the revision (`logs/261-arm1-each.log`, `logs/261-arm3-each.log`, `logs/261-rev-each.log`).
- Full suite: 408 passed, 1 deselected (`logs/261-rev-suite.log`; the pre-existing race named in PR-256/DECISION.md); ASan/UBSan socket tests: 129 passed (`logs/261-rev-asan.log`); black, vim and fuzz tests pass; pylint as on `main` (`logs/261-checks.log`).

## Live run

Lab Qubes OS 4.3.2 (nested), the revision built as dom0 and qube RPMs from `v4.3.15`: `e2e/results/run-dom0.log` (summary in FACTS.md).
