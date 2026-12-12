# features-request on admin.Events kills qvm-start-daemon and admin.Events clients (qubes-core-admin)

Any qube can stop dom0's `qvm-start-daemon` and other `admin.Events` clients (the `qui-*` widgets use the same
`qubesadmin.events.EventsDispatcher`) with one `qubes.FeaturesRequest` call, allowed from `@anyvm` by
`90-default.policy`. qubesd forwards the internal `features-request` event, whose `untrusted_features` argument is
the qube's whole `/features-request/` dict, as one field. 24 values of 3000 bytes make it 72 KB, over the 64 KiB
`StreamReader` limit, so `readuntil()` raises `LimitOverrunError`, which `listen_for_events()` does not catch.

Fix (qubes-core-admin): treat `features-request` as an internal event in `QubesMgmtEventsDispatcher.vm_handler()`.
Optional companion (qubes-core-admin-client): reconnect on `LimitOverrunError` instead of dying.

## Live end-to-end result (nested Qubes OS 4.3.2 in KVM on AWS, dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, dom0 KSM off)

Built RPMs: `qubes-core-dom0-4.3.53-1.u5vcore` (v4.3.53 + 3bc2c0e9), `python3-qubesadmin`/`qubes-core-admin-client-4.3.36-1.u5vcli`
(v4.3.36 + ab82c98). Attack runs as the normal user inside a throwaway debian-13-xfce AppVM (`attack.sh`).

| Run | admin.Events listener | `qvm-start-daemon --watch` | qube restarted afterwards |
|---|---|---|---|
| stock core-dom0 4.3.53-1, client 4.3.36-1 | dies: `LimitOverrunError` | dies: same traceback | no "Starting GUI" (daemon gone) |
| core-dom0 + filter | keeps running, no features-request delivered | keeps running | "Starting GUI" / "Starting AUDIO" |
| client + reconnect (stock qubesd) | one "reconnecting", then events again | one "reconnecting", keeps running | "Starting GUI" |

With the filter, qubesd's own features-request handlers still run (journal: `Ignoring qubes.FeaturesRequest from template-based VM`
from the patched qubesd). Every package was restored afterwards: stock RPMs reinstalled, `rpm -V` shows only the pre-existing
`.M....... /var/run/qubes`, throwaway qube removed.

Limits of this run: dom0 here has no monitor, so `qvm-start-daemon` ran against `Xvnc :19` and was given the test qube's name
instead of `--all` (same event loop); `qubes-guid` itself fails on Xvnc (no shmoverride), so the GUI column shows the daemon's
"Starting GUI" decision, not a window. The `qui-*` widgets were not run here; the same exception in `qui-devices`/`qui-updates`
error dialogs was seen earlier on a bare-metal 4.3.2 desktop (`EXP-U5/finding-02/poc/live-bare-metal host 2-atspi-wedged-widgets.txt` in the lane dir).

## Files
- `live-e2e.log`: full run (setup, stock, fix, companion, restore)
- `journal-qubesd.txt`: qubesd journal lines for the test qube
- `kit/`: `run.sh`, `attack.sh`, `valid.sh`, `printer.py`
- `unit-client-before-after.log`, `ci.txt`: unit tests before/after, black, pylint, merge-tree vs open PRs
- `patches/`: the commits for main and release4.3 (both repos)
- `traces.md`: the trace blocks for the PR body
