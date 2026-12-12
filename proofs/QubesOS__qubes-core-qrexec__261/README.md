# QubesOS/qubes-core-qrexec#261: control-vchan payloads over 4 KiB

PR head: `2e2737bf`. Tested code: the PR commit applied to `v4.3.15` (lab commit `486b4e0b`, `git patch-id` identical to the PR commit), built as `qubes-core-qrexec*-4.3.15-1.fc41.l3pr261` (dom0) and `-fc44.l3pr261` (qubes). See `BUILD.md` for the build and for how the dom0 package was installed only while the test qubes started.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44 qubes. Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## Qubes

| Qube | Agent | Its dom0 `qrexec-daemon` |
|---|---|---|
| `e2e-l3-x261s`, `e2e-l3-b` | stock 4.3.15 | stock 4.3.15 (`a6f5ca99...`) |
| `e2e-l3-x261p`, `e2e-l3-y261p` | PR | PR (`4bb4965a...`, same hash as the binary in the PR RPM) |
| `e2e-l3-x261m` | stock 4.3.15 | PR (mixed) |

The daemon hashes are read from `/proc/<pid>/exe` (`swaplog/qrexec-qrexec-261-f41.log`, `run.log`). The dom0 package was swapped for 24 s under the host lock and the stock RPMs were reinstalled (`rpm -V` clean).

## What was run

Script `t261.sh`, raw output `run.log` and `run-extra.log`. The target service `test.L3Count` prints the length of its argument and counts its input.

## Result

| Check | Stock agent + stock daemon | PR agent + PR daemon |
|---|---|---|
| qube -> qube call with a 4,500-byte service argument (`qrexec-client-vm <target> test.L3Count+<4500 x a>`) | `Request refused`; the caller's dom0 `qrexec-daemon` exits (`Error while vchan recv params4(service_name), exiting`), after which dom0 cannot reach the qube over qrexec (`connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory`) until it is restarted | delivered: the service sees `arglen=4500`; both daemons stay up |
| dom0 -> qube `qvm-run` with a 5,013-byte command line | works (`5001` bytes counted) | works, also with the mixed qube |
| dom0 -> qube `qvm-run` with 8,013 / 20,013 / 60,013-byte command lines (stock only, `run-extra.log`) | work | not run |

Regression: before the long calls, dom0 -> qube calls and short qube -> qube calls worked for all four combinations (stock, PR, mixed stock agent + PR daemon); after them, dom0 calls still worked for the PR and mixed qubes.

So on Xen the failure that a user can hit is the qube -> dom0 trigger message: a service call whose name plus argument is longer than about 4 KiB makes the calling qube's `qrexec-daemon` exit. Long dom0 -> qube command lines already work on stock 4.3.15 (up to 60 KB tested), so the `MSG_EXEC_CMDLINE` part of the change is not needed for them on Xen.

Not covered: the libvchan-socket build (the PR says it deadlocks there) and a PR caller calling a stock target with a long argument.
