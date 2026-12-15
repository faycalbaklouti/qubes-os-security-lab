# Plan: QubesOS/qubes-core-qrexec#261 revision (author: Claude Opus 5.5)

## Problem

A qube that calls a service whose name plus argument is longer than about 4 KiB makes its own dom0 `qrexec-daemon` exit, and the qube has no qrexec until it restarts (shown live on 4.3.2, stock 4.3.15). The control vchan rings are 4096 bytes; the daemon reads `MSG_TRIGGER_SERVICE3`/`4` parameters and forwards command lines to the agent with single `libvchan_recv()`/`libvchan_send()` calls, and the agent reads them the same way. Those fail above the ring size on libvchan-xen and wait forever on libvchan-socket. `[bug:low]` (availability only), QubesOS/qubes-issues#11377.

## Options

A. Keep the PR's code (seven call sites, `txrx-vchan.c` change, type and whitespace edits).

B. Shrink (chosen): `read_vchan_all()`/`write_vchan_all()` at the five call sites that move the variable-length payload, and nothing else:
   - daemon, `handle_message_from_agent()`: the `MSG_TRIGGER_SERVICE3` and `MSG_TRIGGER_SERVICE4` parameter reads;
   - daemon, `handle_cmdline_body_from_client()`: the command-line send in the default-user branch and the `params` plus command-line send in the other branch;
   - agent, `handle_server_exec_request_init()`: the read of `exec_params` plus command line.
   This matches the merged fix `dbc3ac84` (outside contributor), which converted the agent's variable-length trigger send and left the 8-byte header on `libvchan_send()`.

C. Convert every control-vchan send and receive for consistency. Rejected: the fixed-size ones fit the ring; it would touch many lines that change nothing.

D. Refuse long calls in the daemon instead of transporting them (cap at the ring size). Rejected: the protocol allows 65000-byte service names and 65535-byte command lines (`libqrexec/qrexec.h`), and the repository guide lists changing message checks without negotiation for mixed old and new daemons and agents as something to avoid (#182).

## Trade-offs of B

- Mixed versions: with dom0 updated and a target qube still on an old agent, a long-argument call reaches that agent, which fails to read it and exits (no `Restart=`). Today the caller's daemon exits instead, and the target is never reached. Calls up to about 4 KiB behave as before in every combination. The end-to-end run tests this case, and the facts state it as a limitation and a question for the maintainers. Not solved here: it would need a protocol change.
- Dropped from the PR: `ret <= 0` in `read_vchan_all()`/`write_vchan_all()` (blocking reads and writes return at least one byte or -1 on both backends), `int` to `size_t`, whitespace.
- Tests: the PR's daemon test (the four daemon call sites, one 12,000-byte case each) and agent test (the agent's read), unchanged unless the patch round finds lines to cut. They run on libvchan-socket, where an unconverted call waits forever, so each case fails on `main`.

## Verification plan

- CI image (Fedora 41): `xvfb-run ./run-tests`, `USE_ASAN=1 ./run-tests` for the socket tests, vim and fuzz tests (`make -C fuzz test`, because the fuzzers build `qrexec-daemon.c`), black and pylint; three arms for both tests.
- End to end on bare-metal Qubes OS 4.3.2 under the host lock: the commit on `v4.3.15`, dom0 RPM (daemon) and qube RPM (agent). Cases: a 4,500-byte argument call between two patched qubes (delivered; both daemons stay up); the same between two stock qubes with stock dom0 (caller's daemon exits); a patched caller to a stock target (record what happens); normal calls in every combination before and after; long dom0-to-qube command lines. Stock packages restored, `rpm -V` clean, throwaway qubes removed.

Maintainers' preference, evidence: reuse the existing helpers (`dbc3ac84` merged with exactly this pattern); keep compatibility between old agents and new daemons in view (#182, #141); no reformatting of untouched code (guide section 8).

## Decision after round 1 (15 Dec)

Option B. Not held for the mixed-version effect: no small change avoids it (both agents announce protocol 4, no ring-size query), the maintainers want long arguments (662cbf0, dbc3ac84), and the posted head has the same effect. It is measured live (cases 1b, 4, 5), stated in the commit message, and put to the maintainers as a direct question. Tests: one per call site, each run alone with a 30 s cap on base, revert and revision; no set_policy_params(); v3 checks the policy parameters; one helper for the two user branches; agent test renamed. Answers: council round-1/RESPONSES.md.
