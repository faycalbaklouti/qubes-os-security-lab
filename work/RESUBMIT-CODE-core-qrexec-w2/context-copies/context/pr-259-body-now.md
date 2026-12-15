`qrexec-agent`'s main loop passes a fixed 1 s timeout to `ppoll()`, so an idle agent wakes up once per second in every running qube. The only timed work in that loop is closing incomplete trigger requests after `TRIGGER_CLIENT_TIMEOUT`; everything else is event-driven.

This change:
- `expire_trigger_clients()` returns the time until the next pending trigger request expires; with none pending, `ppoll()` waits without a timeout;
- SIGTERM is blocked outside `ppoll()`, like SIGCHLD, so one arriving just before `ppoll()` does not wait for the next event; as `ppoll()` delivers signals only when no fd is ready, the loop condition also checks `sigpending()`;
- the process forked by `handle_new_process()` unblocks SIGTERM again, so the processes the agent starts keep their signal masks.

Evidence:
- Unit tests: 3 new tests in `qrexec/tests/socket/agent.py`. On main, `test_no_wakeups_when_idle` fails (2 or 3 context switches in 3 s of idling, expected 0). `test_sigterm_while_busy` and `test_data_process_sigterm_not_blocked` pass on main and fail in every run when the `sigpending()` check (30/30, also pinned to one CPU core) or the unblock (10/10) is removed. `./run-tests` and `USE_ASAN=1 ./run-tests`: 407 passed; black and pylint as in CI: clean. Some existing tests sometimes fail with `BrokenPipeError`, on main too, at a similar rate.
- Measured on an x86 server CPU (not in a qube), socket-vchan build, idle agent, 6 alternating 60 s windows each: main 59-61 main-thread context switches per minute (median 59.5), this change 0 in every window.
- In a Fedora 44 qube on nested Qubes 4.3 (real Xen), with this change on qrexec 4.3.15, the idle agent waits in `ppoll()` without a timeout: 0 main-thread context switches per 60 s in 3 windows (stock: 60-64 in 4). 200 `qvm-run` and 200 refused `qrexec-client-vm` calls end as with stock (some allowed ones hung with either agent, in dom0's data-vchan connect). SIGTERM stops it (3 restarts, 1 shutdown). Raw logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/6b3d17ada400f3082ff1086589324228000488b3/impl/vm-idle/evidence/live-lab-qrexec-agent/README.md

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, Fedora 44 qubes): this commit on top of v4.3.15, built as RPMs and installed in a template clone, next to a qube with the stock 4.3.15 agent. Idle agent main-thread context switches per 60 s: stock 60, 59, 62; with this change 0, 0, 0. 200 `qvm-run` calls (74.4 s stock, 77.8 s with this change, no failures), three SIGTERM restarts and shutdown behaved the same as stock. The trigger-request expiry path (`TRIGGER_CLIENT_TIMEOUT`) was not exercised live; only the unit tests cover it. Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1115627b62fa18ecf73f0369c926c3fe6131d6c/proofs/QubesOS__qubes-core-qrexec__259/README.md

4.3: `release4.3` has the same timeout; the commit cherry-picks cleanly and the new tests pass there.

#252/#255/#257 touch the same files (`git merge-tree` clean; I can rebase if needed).

Full traces of the bare-metal run above (verbatim; lab host names removed):

<details><summary>Before and after: idle agent context switches (stock 4.3.15 qube vs this change)</summary>

```text
== idle main-thread context switches per 60 s, sampled inside each qube by a detached sampler (no qrexec calls during the windows)
-- e2e-l3-astock (epoch, cumulative main-thread ctxt switches)
window 1: 60 switches in 60 s
window 2: 59 switches in 60 s
window 3: 62 switches in 60 s
-- e2e-l3-a259 (epoch, cumulative main-thread ctxt switches)
window 1: 0 switches in 60 s
window 2: 0 switches in 60 s
window 3: 0 switches in 60 s
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1115627b62fa18ecf73f0369c926c3fe6131d6c/proofs/QubesOS__qubes-core-qrexec__259/traces/02-before-and-after-idle-agent-context-swit.txt

</details>

<details><summary>Regression: 200 qvm-run calls, SIGTERM restarts, shutdown</summary>

```text
== 200 sequential qvm-run calls each
e2e-l3-astock: 200 calls, failures=0, 74.4 s
e2e-l3-a259: 200 calls, failures=0, 77.8 s
== SIGTERM: systemctl restart qubes-qrexec-agent x3 (time inside qube)
e2e-l3-astock: restart 47 ms, active=active
e2e-l3-astock: restart 70 ms, active=active
e2e-l3-astock: restart 20 ms, active=active
e2e-l3-astock: agent answers after restarts
e2e-l3-a259: restart 65 ms, active=active
e2e-l3-a259: restart 36 ms, active=active
e2e-l3-a259: restart 20 ms, active=active
e2e-l3-a259: agent answers after restarts
== shutdown time
e2e-l3-astock shutdown 2.9 s
e2e-l3-a259 shutdown 3.2 s
== done 2026-12-12T09:57:30Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1115627b62fa18ecf73f0369c926c3fe6131d6c/proofs/QubesOS__qubes-core-qrexec__259/traces/03-regression-200-qvm-run-calls-sigterm-res.txt

</details>

Written with AI assistance.
