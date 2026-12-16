# Plan: QubesOS/qubes-core-qrexec#261, rewrite (author: Claude Opus 5.5)

## Problem

A qube that calls a service whose name plus argument is longer than about 4 KiB makes its own dom0 `qrexec-daemon` exit, so the qube has no qrexec until it restarts (shown on 12 Dec on Qubes OS 4.3.2, stock 4.3.15: `Error while vchan recv params4(service_name), exiting`). The control vchan rings are 4096 bytes. Since dbc3ac84 (an outside contributor's merged fix, in 4.3.15) the agent sends a long request in parts, but the daemon still reads it with one `libvchan_recv()`, and a long call then goes on as a command line that the daemon forwards and the target's agent reads in one piece too. `[bug:low]`, QubesOS/qubes-issues#11377 (ours).

## Why a rewrite

The posted commit 2e2737bf was written by Gemini 4 Carbon, so it is written again. It also changes three calls that move fixed or short data, changes `read_vchan_all()`/`write_vchan_all()` to fail on a 0 return (which would make a transient empty read fatal on a non-blocking vchan), and edits a type and whitespace.

## Owner note (C1.2)

1. Owners: `handle_message_from_agent()` in the daemon reads the `MSG_TRIGGER_SERVICE3`/`4` parameters; `handle_cmdline_body_from_client()` forwards a command line to the agent; `handle_server_exec_request_init()` in the agent reads it.
2. Existing helpers: `read_vchan_all()`/`write_vchan_all()` (`libqrexec/txrx-vchan.c`), which dbc3ac84 used for the agent's send, leaving the 8-byte header on `libvchan_send()`.
3. Siblings: headers, the 8-byte `params` and the default user name fit the ring and stay on single calls.
4. Places this patch will change: the two parameter reads, the two command-line sends (explicit user and `DEFAULT:`), the agent's read.

## Options

A. Keep the posted code. Rejected (above).
B. Chosen: the helpers at those five calls and nothing else, the pattern of dbc3ac84.
C. Convert every control-vchan call. Rejected: the others fit the ring.
D. Refuse long requests in the daemon. Rejected: the protocol allows 65000-byte service names and 65535-byte command lines (`libqrexec/qrexec.h`), Marek raised the `policy.RegisterArgument` limit to 65000 in 662cbf0, and the guide lists changing message checks without negotiation as something to avoid (#182).

## Mixed versions (stated, and asked)

A qube's agent comes from its template and the daemon from dom0. With only dom0 updated, a long call no longer kills the caller's daemon; it reaches the target, whose old agent still reads the command line in one piece and probably exits (to be measured). Calls whose messages fit in 4 KiB behave as before in every combination. Both agents announce the same protocol version, so avoiding it needs a protocol change, which I'd rather ask about than guess: the body ends with that question.

## Tests (existing classes and helpers, 12,000-byte payloads over the socket backend)

`TestDaemon`: a long `MSG_TRIGGER_SERVICE4` request and a long `MSG_TRIGGER_SERVICE3` request reach the policy program; a long command line is forwarded for an explicit user and for `DEFAULT:`. `TestAgentExecQubesRpc` or `TestAgent`: a long `MSG_EXEC_CMDLINE` runs. Each fails or blocks on main and with the fix reverted (run alone under `timeout`), and passes with it. Commits: (1) the fix, (2) the tests.

## End-to-end proof

perf2bm (bare metal, KSM off), dom0 package installed under `/root/e2e/LOCK` only while the test qubes start (their per-qube daemon keeps the binary it started with), then stock reinstalled and `rpm -V` clean. Qubes: stock agent with stock daemon, patched agent with patched daemon (two), stock agent with patched daemon. Cases: a qube-to-qube call with a 4,500-byte argument (stock, patched, and patched caller to the stock-agent target); `qrexec-client -d <qube> user:<5,000-byte command>` and the `DEFAULT:` form (stock and patched; the 12 Dec run used `qvm-run`, which sends the command on stdin through `qubes.VMShell` and so never sent a long command line); short calls in every combination before and after.

## Text

From FACTS.md: what breaks (the caller loses qrexec), the cause in one sentence, the change in one sentence, the mixed-version limit and the question. Maintainers' preference: reuse the helpers as dbc3ac84 did, keep old agents and new daemons in view (#182, #141), no unrelated edits (guide section 8).

## Decision after round 1 (16 Dec)

Option B (the critic's choice too). Changes from round 1: separate v3 and v4 daemon tests with one helper and no set_policy_params(); one agent test next to test_exec_cmdline; the live matrix covers all four agent/daemon combinations, a must-keep-working list and the state of the target after a long call; the CI set per commit plus ASan, fuzz and vim on the final tree. Answers: COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-261/round-1/RESPONSES.md.
