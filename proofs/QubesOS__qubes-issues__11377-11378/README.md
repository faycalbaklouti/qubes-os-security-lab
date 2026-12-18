# qubes-issues#11377 and #11378: two qrexec patches tested in Fedora containers

Both qrexec fixes were tested in Fedora 41 and 44 containers, not on Qubes OS. For [QubesOS/qubes-issues#11377](https://github.com/QubesOS/qubes-issues/issues/11377), patch 01 sends qrexec control messages over 4 KiB in parts. For [QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378), patch 02 checks the tokens that `policy.RegisterArgument` writes. Both patches apply to qubes-core-qrexec `main` at `af105736`, and both containers gave the same results.

Neither patch is the current fix. As of 18 December 2026:

- Patch 01 went out as [QubesOS/qubes-core-qrexec#261](https://github.com/QubesOS/qubes-core-qrexec/pull/261), which was closed without merging on 16 December 2026. A live run of a reworked version showed why: with the change in dom0, a 4,500-byte call from another qube made a target qube with the official agent lose qrexec ([record](../QubesOS__qubes-core-qrexec__261-v3/README.md)).
- Patch 02 went out as [QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), which is open. Its revision of 16 December checks each new rule with the policy parser instead and has [its own record](../QubesOS__qubes-core-qrexec__262-v3/README.md).

## Result

| Check | `main` | With the patch |
|---|---|---|
| Patch 01: a long request over a 4096-byte ring, with ASan and UBSan | the daemon exits | the request runs |
| Patch 01: the two new socket tests | both time out (exit code 124) | both pass |
| Patch 02: the new policy test | fails, for a reason unrelated to the bug | passes |

Harness output for the first row:

```text
ASAN PRE-FIX: trigger_ok=False exec_ok=False cli_vm=-1 cli_dom0=125 daemon_rc=1
ASAN POST-FIX: trigger_ok=True exec_ok=True cli_vm=126 cli_dom0=0 daemon_rc=None
```

The policy test failed on `main` only because the container had no `/run/qubes/policy.d`. The [re-run for #11378](../QubesOS__qubes-issues__11378/README.md) creates that directory and shows the real failure.

The full `./run-tests` suite passed, including the new tests: 406 tests with patch 01 and 405 with patch 02. The patch 01 code builds with `-Wall -Wextra -Werror` for both backends, `BACKEND_VMM=xen` and the socket backend. Each of the repository's three fuzzers ran 100,000 times on that build without crashing. pylint reports no new message for either patch.

## How it ran

Each container checks out `main` at `af105736` three times: with only the new tests, with patch 01 and with patch 02. Before the qrexec build, the harness builds libvchan-xen from its commit `6a629c8` with one patch applied, "vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs".

## Files

The files retain the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`01-02-qrexec-fc41.log`](01-02-qrexec-fc41.log), 278605 bytes: the full run in the Fedora 41 container
- [`01-02-qrexec-fc44.log`](01-02-qrexec-fc44.log), 264510 bytes: the same in Fedora 44
- [`01-02-pylint-fc41.log`](01-02-pylint-fc41.log), 9528 bytes: pylint on `main` and with each patch, Fedora 41
- [`01-02-pylint-fc44.log`](01-02-pylint-fc44.log), 9518 bytes: the same in Fedora 44

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
