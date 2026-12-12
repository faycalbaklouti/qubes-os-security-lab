# QubesOS/qubes-core-qrexec#259: idle qrexec-agent wake-ups

PR head: `5bd47686`. Tested code: the PR commit applied to `v4.3.15` (commit `d6a14cd3` in the lab build, same `+`/`-` lines as the PR), built as `qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr259` (see `BUILD.md`).

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`, dom0 `qubes-core-qrexec-dom0-4.3.15-1.fc41` (stock, unchanged). Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## What was run

Two AppVMs started side by side: `e2e-l3-astock` (stock `qubes-core-qrexec-vm-4.3.15-1.fc44`) and `e2e-l3-a259` (PR build). Script: `t259.sh`; raw output: `run.log`.

1. Idle wake-ups: a detached sampler inside each qube read the agent main thread's voluntary + involuntary context switches from `/proc/<pid>/task/<pid>/status` at 0, 60, 120 and 180 s. No qrexec call ran during the windows.
2. 200 sequential `qvm-run --pass-io <qube> true` calls from dom0 per qube.
3. SIGTERM: `systemctl restart qubes-qrexec-agent` three times in each qube, then a call through the restarted agent.
4. `qvm-shutdown --wait` time.

## Result

| Check | Stock 4.3.15 | PR |
|---|---|---|
| Agent main-thread context switches per 60 s idle (3 windows) | 60, 59, 62 | 0, 0, 0 |
| 200 `qvm-run` calls | 0 failures, 74.4 s | 0 failures, 77.8 s |
| `systemctl restart` (SIGTERM) x3 | 47, 70, 20 ms, agent answers after | 65, 36, 20 ms, agent answers after |
| Shutdown | 2.9 s | 3.2 s |

Regression: normal calls, agent restarts and shutdown behave the same as stock.

Not covered: the trigger-request expiry path (`TRIGGER_CLIENT_TIMEOUT`) was not exercised live; it is covered by the PR's unit tests only.
