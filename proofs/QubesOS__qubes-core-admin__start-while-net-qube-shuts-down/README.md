# qubesd: a qube started while its net qube shuts down fails with "Got empty response from qubesd"

**This bug has no security impact.** On stock Qubes OS 4.3.2, `qvm-start` failed in all 5 attempts to start a qube while its net qube shut down, with this message:

```text
Error: Got empty response from qubesd. See journalctl in dom0 for details.
```

qubesd logs an unhandled exception, `qubesdb.Error: (104, 'Connection reset by peer')`, and keeps running. The qube doesn't start, so it sends nothing. The user gets an internal error instead of a message about the net qube.

## Cause

A net qube counts as running during shutdown, so dom0 proceeds with the start. Before the qube starts, qubesd writes the connected addresses to the net qube's QubesDB. `on_pre_spawn()` calls `reload_connected_ips()` for this ([net.py, lines 767-775](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L767-L775) and [lines 548-565](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L548-L565)). While the net qube shuts down, that connection is gone, and the write raises `qubesdb.Error`. The handler of the admin API logs it as unhandled ([api/\_\_init\_\_.py, lines 393-402](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/api/__init__.py#L393-L402)), and the client prints the empty-response error.

The links point at qubes-core-admin v4.3.53, the version in Qubes OS 4.3.2. On 15 December 2026, upstream `main` had the same code at fb2b66d8: [net.py, lines 764-772](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L764-L772) and [lines 544-561](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L544-L561).

## Test

The test ran on bare-metal Qubes OS 4.3.2 with stock packages. KSM (kernel samepage merging) was off, though no result here depends on timing or memory. [dom0-env.txt](dom0-env.txt) records the system details and four package versions, including qubes-core-dom0 4.3.53-1.fc41.

Both test qubes used the stock fedora-44-xfce template. The test starts `c1` behind `fw1`, an app qube providing its network. The test ran these steps in dom0 once for each delay in the table below ([run-start-while-shutdown.sh](tools/run-start-while-shutdown.sh)):

1. Start `fw1`, with `c1` halted.
2. Start `qvm-shutdown --force fw1` in the background.
3. After the delay, run `qvm-start c1`.

| Delay | State of `fw1` at the start request | `qvm-start c1` |
|---|---|---|
| 0.2 s | Transient | exit code 1, "Got empty response from qubesd" |
| 0.5 s | Transient | exit code 1, "Got empty response from qubesd" |
| 0.7 s | Transient | exit code 1, "Got empty response from qubesd" |
| 0.9 s | Transient | exit code 1, "Got empty response from qubesd" |
| 1.1 s | Transient | exit code 1, "Got empty response from qubesd" |

All five starts produced the same traceback, and qubesd remained active after the last one (`S3: qubesd active=active` in [events.log](events.log)). First traceback excerpt, without the journal prefix ([qubesd-journal.txt](qubesd-journal.txt) has it in full):

```text
ERROR: vm.c1: Start failed: (104, 'Connection reset by peer')
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.Start' dest=b'c1' arg=b'' len(untrusted_payload)=0
  File "/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py", line 773, in on_pre_spawn
  File "/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py", line 564, in reload_connected_ips
qubesdb.Error: (104, 'Connection reset by peer')
```

## First observation

The main runs of the start-up and shutdown tests, on another bare-metal Qubes OS 4.3.2 machine, requested 7 starts while the firewall qube shut down. 3 of them failed with the same error and traceback: [A4-d1](../QubesOS__qubes-issues__11352__start-up-and-shutdown/runs/A4-d1/events.log), with the firewall qube in the Dying state, and [A4b-d0.6](../QubesOS__qubes-issues__11352__start-up-and-shutdown/runs/A4b-d0.6/events.log) and [A4b-d0.9](../QubesOS__qubes-issues__11352__start-up-and-shutdown/runs/A4b-d0.9/events.log), in the Transient state. The traceback is in [a4-qubesd-exception.txt](../QubesOS__qubes-issues__11352__start-up-and-shutdown/a4-qubesd-exception.txt). 3 other starts failed with a libxl error, A4-d0, A4b-d0 and A4b-d0.3. In the 7th, A4b-d1.2, dom0 started the firewall qube again first and then the qube.

## Related

The test of the fix for [advisory 78](../../advisories/02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md) saw a similar failure when the net qube of a qube changes. `qvm-prefs` set a new net qube while the old one shut down and answered `qvm-prefs: error: Failed to access 'netvm' property`. qubesd logged an unhandled exception from the property setter, with the stock package and with the fix. The change took effect anyway ([events.log, line 4](../QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress2/events.log), [journal excerpt](../QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress2/s01-journal-excerpt.txt), [result](../QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress2/results.txt)). That excerpt ends before the last line of the exception, so it doesn't show whether the cause is the same.

## Not covered

- Starts at system start-up or shutdown, and qubes that start automatically.
- A disposable as the started qube.
- Other kinds of net qube, such as sys-net or a VPN qube.
- A fix. None was written or tested.

## Files

| File | Content |
|---|---|
| [events.log](events.log) | the steps of the test with the clock of dom0, and the output of each `qvm-start` |
| [qubesd-journal.txt](qubesd-journal.txt) | the qubesd journal from the first start request to the end of the test |
| [dom0-env.txt](dom0-env.txt) | dom0 of the test machine: host name, boot ID, kernel, Xen, the value of `/sys/kernel/mm/ksm/run`, packages |
| [tools/run-start-while-shutdown.sh][driver] | the part of the test driver that ran these starts |

[driver]: tools/run-start-while-shutdown.sh

Only the test qube names changed in these files, to `c1` and `fw1`, and both logs cover only this test. The script needs two shell variables: `EV`, the event log, and `LOGDIR`, a folder for its output. It also needs a qube `c1` whose net qube is `fw1`.

Models used: finding by Claude Opus 5.5, reproduction by Gemini 4 Neon, review of this text by GPT 6.3 Astra, text by Claude Opus 5.5.

Written with AI assistance.
