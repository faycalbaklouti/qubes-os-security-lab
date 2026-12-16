# A qube that halts right at its shutdown timeout stays "Running" in qubesd

On Qubes OS 4.4 (development), qubesd can keep showing a qube as Running if it halts just as the shutdown wait times out. Xen then has no domain, and libvirt reports "shut off", but `qvm-ls` shows Running. `qvm-start` answers "Domain is already running" and `qvm-remove` refuses. Neither `qvm-shutdown` nor `qvm-kill` clears the state. It lasts until qubesd restarts. In the first run, a qrexec call to that qube was refused as well.

Any qube whose shutdown takes about as long as its `shutdown_timeout` (60 seconds by default) can hit it.

The tests showed no security impact. The wrong state belongs to the qube that halted, and restarting qubesd clears it. A qube that delays its own shutdown only blocks its own management.

## Result

| Run | Shutdown | Halted at | qubesd afterwards |
|---|---|---|---|
| Second | qubesd's shutdown with wait, `shutdown_timeout=3` | 2.2 s, by `poweroff -f` in the qube | Running; Xen has no domain, libvirt "shut off" |
| Second, control | `qvm-shutdown --wait --timeout=1`, `shutdown_timeout` not set | 0.2 to 1.4 s, by `poweroff -f` in the qube | Halted in 7 of 7 attempts |
| First | `qvm-shutdown --wait` of a log qube, `shutdown_timeout` 60 s (default) | about 60 s, by itself | Running 14 minutes later; Xen has no domain |

In both runs, `systemctl restart qubesd` restored Halted.

## The decisive lines

From [the second run](logs/verification/f03b.log), lines 9-31 and 56-60:

```text
--- Attempt 1 (admin.vm.Shutdown+wait, shutdown_timeout=3, guest poweroff -f at 2.2s) ---
$ qvm-start ver-f03  [rc=0]
qubesd_call raised after 3.03s QubesVMShutdownTimeoutError: Domain shutdown timed out: 'ver-f03'
After attempt 1: xl='NO_XL_DOMAIN' virsh='shut off' qvm-ls='ver-f03|Running'
[...]
  OUT: ver-f03  Running  AppVM  green  fedora-44-xfce   fedora-44-xfce  -
[...]
  ERR: Error: Starting qube failed: ver-f03: Domain is already running
[...]
  ERR: qvm-remove: error: Domain is not powered off: 'ver-f03'
[...]
>>> RESTARTING qubesd TO RECOVER:
$ systemctl restart qubesd  [rc=0]
$ qvm-ls ver-f03  [rc=0]
  OUT: NAME     STATE   CLASS  LABEL  ACTIVE-TEMPLATE  TEMPLATE        NETVM
  OUT: ver-f03  Halted  AppVM  green  fedora-44-xfce   fedora-44-xfce  -
```

The qubesd journal in the same log has the halt 3 seconds after "Begin shutting down" (lines 47-48). Later shutdowns run `xl shutdown` on a domain that no longer exists (lines 50 and 52). The control runs are in [f03.log](logs/verification/f03.log).

The first run's case is in the qubes.Log logs. In section 4 of [l3_log_edge.py.log][l3], `qvm-shutdown --wait logvm` reported "Retrying shutdown of qubes that timed out", and libvirt reported the halt at 18:38:28. A `qubes.Log` call to the qube was then refused, and dom0 found no qrexec socket for it (section 4a). `qvm-start logvm` answered "Domain is already running". In section 0 of [l3b_log_enospc.py.log][l3b], the qube was still Running in qubesd while `xl list logvm` answered "invalid domain identifier", and it was Halted after `systemctl restart qubesd`.

## Cause

This is a reading of the source on `main` [fb2b66d8][main], and it matches the order of events in the logs. `shutdown()` saves the power state, sets "Halting" and waits for the stop event, with the shutdown timeout as its limit. When the wait times out, the `except` block puts the saved state, "Running", back ([qubesvm.py, lines 2044-2104][shutdown]). If the qube stopped during the wait, that overwrites the "Halted" that the stop handler set ([lines 1923-1929][stopped]). qubesd reads the state from libvirt only when no state is cached ([lines 3034-3035][cached]), so the wrong state stays. The cache came with commit [bec21370] ("Cache libvirt domain state"), which is on `main` only, not on `release4.3`. A closed pull request, [qubes-core-admin#941], was about the same wait and its timeout.

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine, installed from the 14 December 2026 development image, with `qubes-core-dom0` 4.4.1-1.96. The installed `qubes/vm/qubesvm.py` is the file from qubes-core-admin `main` at e4f81ba1. `main` at fb2b66d8 differs from it only by 54618967, which renames a call made when a qube asks to reboot. None of these runs rebooted a qube. KSM was on in the host and off in dom0. The runs establish neither duration nor frequency. The [lab record][lab] has the versions and hashes.

## How to reproduce

In dom0, with a test qube:

```sh
qvm-create --class AppVM --template fedora-44-xfce --label green --property shutdown_timeout=3 test-shutdown
qvm-start test-shutdown
```

Then make the qube power off by itself a little before the timeout while dom0 asks for a shutdown and waits, for example `qvm-run -u root test-shutdown 'sleep 2.2; poweroff -f' &` followed at once by `qvm-shutdown --wait test-shutdown`. Check `qvm-ls test-shutdown` and `xl list test-shutdown`. This sequence wasn't run as written. The second run asked qubesd directly for the shutdown with wait, and its log doesn't show how it started the power-off in the qube. The timing is a race, so one attempt may not be enough. `systemctl restart qubesd` clears the state.

## Not covered

- How often a natural shutdown lands on the timeout.
- Qubes OS 4.3.
- Real hardware.
- A fix.

## Files

- [logs/verification/f03b.log](logs/verification/f03b.log): the second run's reproduction.
- [logs/verification/f03.log](logs/verification/f03.log): the second run's control, in which the qube powered off 0.2 to 1.4 seconds after the shutdown request.
- The first run's case: [l3_log_edge.py.log][l3] and [l3b_log_enospc.py.log][l3b] in the qubes.Log proof folder.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[main]: https://github.com/QubesOS/qubes-core-admin/tree/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[shutdown]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L2044-L2104
[stopped]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1923-L1929
[cached]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L3034-L3035
[bec21370]: https://github.com/QubesOS/qubes-core-admin/commit/bec21370
[qubes-core-admin#941]: https://github.com/QubesOS/qubes-core-admin/pull/941
[l3]: ../QubesOS__qubes-core-agent-linux__qubes-log-service/logs/first-run/l3_log_edge.py.log
[l3b]: ../QubesOS__qubes-core-agent-linux__qubes-log-service/logs/first-run/l3b_log_enospc.py.log
[lab]: ../QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md

Nothing on this page was checked by hand.

Models used: the finding and its cause by Gemini 4 Neon, the first run's recovery by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
