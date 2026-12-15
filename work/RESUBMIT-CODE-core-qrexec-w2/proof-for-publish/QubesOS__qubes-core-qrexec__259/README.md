# qrexec-agent: no idle wakeups (QubesOS/qubes-core-qrexec#259)

With the change, the qrexec agent of an idle qube no longer wakes up once a second. On bare-metal Qubes OS 4.3.2 its main thread switched 59 to 60 times per idle minute with the 4.3.15 agent. With the change it didn't switch at all, and everything else the agent does behaved the same.

These runs test the revision of 15 Dec 2026, commit `041bbcd8` on top of `main`. For the test it was built on top of the installed release, 4.3.15.

## Results

| | 4.3.15 agent | with the change |
|---|---|---|
| idle, three 60 s windows | 59, 60, 60 | 0, 0, 0 |
| 4 s while a trigger request was incomplete | 4 | 4 |
| 60 s after that request was dropped | 60 | 0 |
| 20 allowed calls between qubes | 20 returned the output | 20 returned the output |
| a denied call | 126, Request refused | 126, Request refused |
| 200 `qvm-run` calls (100 default user, 100 root) | 0 failures, 32.9 s | 0 failures, 35.0 s |
| three restarts of the agent service | 22, 22, 50 ms | 27, 34, 49 ms |
| qube shutdown | 2.5 s | 2.8 s |

The table below shows which signals each process blocked during a root service call. SIGTERM is `0x4000` and SIGCHLD `0x10000`.

| process | 4.3.15 agent | with the change |
|---|---|---|
| agent main loop | 0 | 0 |
| data handling process | 0 | 0 |
| logger for the service's stderr | `0x10000` | `0x10000` |

## Setup

- The host runs bare-metal Qubes OS 4.3.2 with Xen 4.19.6. KSM was off, since the wakeup count is a performance measurement. No dom0 package was changed.
- The stock qube is an AppVM of `fedora-44-xfce` with the official 4.3.15 agent package.
- The test qube is an AppVM of a clone of that template. The clone got the change with `rpm -Uvh`, and `rpm -V` was clean. A Fedora 44 container built the packages. Their hashes are in `rpms.sha256`.
- A sampler started with `systemd-run` read the idle windows inside each qube, so no qrexec call ran during them.
- The incomplete trigger request was one byte of an 8-byte header, held open for 15 s. The agent dropped it after 5 s and logged "Timed out waiting for trigger request".
- The script removed the throwaway qubes, the clone and the test policy file afterwards.

## Files

- `run-259.log` is the main run, made by `e2e-259.sh`.
- `run-259b.log` is the blocked-signal check, made by `e2e-259b.sh`.
- `unit-tests/` has the repository's tests, run in its Fedora 41 CI image. The idle test fails on `main` with the new tests, passes with the change and fails with the change reverted. Each SIGTERM test fails when its part of the change is removed. The folder also has the whole suite, the sanitizer run and the lint job.
- `build/` has the container recipe and the commit the packages were built from.

Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, text by Claude Opus 5.5.
