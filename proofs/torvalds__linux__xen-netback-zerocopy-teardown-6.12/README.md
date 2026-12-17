# xen-netback on Linux 6.12: the zerocopy teardown race needs bridged forwarding (proof)

On Linux 6.12, the xen-netback zerocopy teardown race showed up only when the backend bridged the guests' vifs. With a bridge, the zerocopy completion of a forwarded packet runs in the RX thread of the receiving vif. The same test-only 300 ms delay as before then makes the backend write to a freed queue and panic. With the routing a Qubes OS net qube does, every traced completion ran in softirq, and the delay never fired.

This page adds these 6.12.122 runs to the [first proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e3799b0fff313b9169464cd3effb049a40a15831/proofs/torvalds__linux__xen-netback-zerocopy-teardown/README.md), which showed the race on 6.18. Unmodified code didn't crash in any run, and no bridged disconnect cycle ran without the delay.

## Why the forwarding mode matters before 6.17

A completion that runs in softirq is safe, because the teardown waits for softirq work before it frees the queue (see the first proof). So what matters is where a forwarded packet drops the grant-mapped fragments of the sending guest.

- In 6.12.122, the core receive path copies the fragments with `skb_orphan_frags_rx()` just before the last protocol handler gets the packet. That call is at `net/core/dev.c:5850`. For routed traffic the handler is `ip_rcv()`, so the copy and the completion happen in softirq, before the packet is routed.
- A bridge port's receive handler runs earlier and consumes every frame it forwards (`RX_HANDLER_CONSUMED`, `net/core/dev.c:5774`). Such a packet never reaches the copy. It keeps the sender's fragments until the RX thread of the receiving vif frees it, in task context.
- d2527ad3a9e1 ("net: preserve MSG_ZEROCOPY with forwarding") moved the copy into local IP delivery. It is first in v6.17-rc1. From then on routed packets keep the fragments too, which is the 6.18 result of the first proof.
- The wake-up after the decrement came in with 57b229063ae6 ("xen/netback: Wake dealloc thread after completing zerocopy work"), first in v4.2-rc7. Before it, the decrement was the last access to the queue.

By source, upstream kernels from 4.2 on should have the window with bridged forwarding, and kernels from 6.17 on with routed forwarding as well. Nobody ran these bounds: only 6.12.122 ran here, and 6.18 in the first proof. A distribution kernel with backports can differ. The commands and their output are in [`logs/source/06-orphan-call-and-wakeup-history.log`](logs/source/06-orphan-call-and-wakeup-history.log).

## Results

KSM was off, so page merging didn't change the timing (`ksm_run=0` at the start of both run logs). "Shipped" is the unmodified module of the kernel-612 6.12.122-1 package, and the other builds are the test builds described below. Only the runs with an entry in the "Delay" column used the test delay.

| Run | Forwarding | Netback build | Delay | Result | Log |
|---|---|---|---|---|---|
| Trace, local delivery | none | shipped | no | 5,000 of 5,000 completions in softirq | [trace](logs/bare-metal/l3-routing/trace-local.txt) |
| Trace, default firewall | routed | shipped | no | 5,000 of 5,000 in softirq | [trace](logs/bare-metal/l3-routing/trace-fwd-default.txt) |
| Trace, inter-qube rule | routed | shipped | no | 5,000 of 5,000 in softirq | [trace](logs/bare-metal/l3-routing/trace-fwd-allowed.txt) |
| Disconnect cycles, 4 CPU hogs | routed | shipped | no | 30 cycles, 30 of 30 bursts sent, no oops | [logs](logs/bare-metal/l3-routing/stock-storm.txt) |
| Delay | routed | delay | 300 ms `mdelay()` | 10 cycles, delay fired 0 times, no oops | [logs](logs/bare-metal/l3-routing/ver612-arm1-mdelay/) |
| Sleep | routed | delay | 300 ms `msleep()` | 10 cycles, fired 0 times, no oops | [logs](logs/bare-metal/l3-routing/ver612-arm1b-msleep/) |
| Delay + fix | routed | delay + fix | 300 ms `mdelay()` | 10 cycles, fired 0 times, no oops | [logs](logs/bare-metal/l3-routing/ver612-arm2-fix-mdelay/) |
| Delay, fix reverted | routed | delay | 300 ms `mdelay()` | 10 cycles, fired 0 times, no oops | [logs](logs/bare-metal/l3-routing/ver612-arm3-revert-mdelay/) |
| Fix alone | routed | fix | no | 30 cycles, 30 of 30 bursts sent, no oops | [logs](logs/bare-metal/l3-routing/ver612-arm4-fix-only/) |
| Trace, bridge | bridged | shipped | no | 5,000 of 5,000 in the receiving vif's RX thread, task context, preempt count 0 | [trace](logs/bare-metal/l2-bridge/trace-bridge-612.txt) |
| Delay | bridged | delay | 300 ms `mdelay()` | freed queue in cycle 1: `Oops: 0002`, `Kernel panic` | [logs](logs/bare-metal/l2-bridge/bridge-arm1-mdelay/) |
| Sleep | bridged | delay | 300 ms `msleep()` | freed queue within the first 11 s, same oops and panic | [logs](logs/bare-metal/l2-bridge/bridge-arm1b-msleep/) |
| Delay + fix | bridged | delay + fix | 300 ms `mdelay()` | 10 cycles, delay fired 500 times, 10 of 10 bursts sent, no oops | [logs](logs/bare-metal/l2-bridge/bridge-arm2-fix-mdelay/) |
| Delay, fix reverted | bridged | delay | 300 ms `mdelay()` | freed queue in cycle 1, same oops and panic | [logs](logs/bare-metal/l2-bridge/bridge-arm3-revert-mdelay/) |

The summary lines of every run are in the [routed run log](logs/bare-metal/l3-routing/ver612-suite.log) and the [bridged run log](logs/bare-metal/l2-bridge/ver612-bridge.log).

In all three bridged faults, the faulting address is the reported queue plus `0xea30`. That offset is where the dealloc wait queue sits: the shipped module adds it to the queue pointer before it calls `__wake_up()`, as the [package check](logs/source/02-rpm-checks-612.log) shows.

## Decisive lines

Bridged delay run, selected lines from the console of the net qube ([console-net.log](logs/bare-metal/l2-bridge/bridge-arm1-mdelay/console-net.log)):

```text
[2026-12-17 20:39:34] [   45.469242] xen_netback:ver_probe_gap: eu17v-612: queue ffffc9000192c680 unmapped before wake_up (sleep=0 preemptible=1)
[2026-12-17 20:39:34] [   45.469266] BUG: unable to handle page fault for address: ffffc9000193b0b0
[2026-12-17 20:39:34] [   45.469302] Oops: Oops: 0002 [#1] PREEMPT SMP NOPTI
[2026-12-17 20:39:34] [   45.469334] RIP: 0010:__raw_spin_lock_irqsave+0x1e/0x40
[2026-12-17 20:39:34] [   45.469484]  __wake_up+0x21/0x60
[2026-12-17 20:39:34] [   45.469508]  xenvif_rx_copy_flush+0xdf/0x160 [xen_netback]
[2026-12-17 20:39:34] [   45.469519]  xenvif_kthread_guest_rx+0x1ef/0x380 [xen_netback]
[2026-12-17 20:39:34] [   45.469864] Kernel panic - not syncing: Fatal exception
```

Shipped module, bridged, first stack of a forwarded completion:

```text
 vif347.0-q1-gue-1148    [001] .....    33.702886: <stack trace>
 => kprobe_trace_func
 => kprobe_dispatcher
 => kprobe_ftrace_handler
 => 0xffffffffc06e90de
 => xenvif_zerocopy_callback
 => skb_release_data
 => sk_skb_reason_drop
 => xenvif_rx_copy_flush
 => xenvif_kthread_guest_rx
 => kthread
 => ret_from_fork
 => ret_from_fork_asm
```

Shipped module, routed with the inter-qube rule, first stack of a completion:

```text
          <idle>-0       [000] ..s1.    33.166943: <stack trace>
 => kprobe_trace_func
 => kprobe_dispatcher
 => kprobe_ftrace_handler
 => 0xffffffffc06d30de
 => xenvif_zerocopy_callback
 => skb_copy_ubufs
 => __netif_receive_skb_core.constprop.0
 => __netif_receive_skb_one_core
 => netif_receive_skb
 => xenvif_tx_submit
 => xenvif_poll
 => __napi_poll
 => net_rx_action
 => handle_softirqs
 => __irq_exit_rcu
```

Routed delay run after its 10 cycles. The counter `ver_delayed_cnt` counts the completions that got the delay:

```text
[20:30:50] ARM ver612-arm1-mdelay t=21s STORM_DONE det=0 oops=0
/sys/module/xen_netback/parameters/ver_delay_ms:300
/sys/module/xen_netback/parameters/ver_delayed_cnt:0
/sys/module/xen_netback/parameters/ver_unmapped_cnt:0
/sys/module/xen_netback/parameters/ver_use_sleep:N
```

## How the runs worked

- Machine: Qubes OS 4.3.2 on bare metal, `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`, 6 CPUs, about 32 GB of RAM. All runs used one dom0 boot on 17 Dec 2026, between 20:28 and 20:46 UTC.
- Qubes: four throwaway AppVMs from `fedora-44-xfce`. A net qube without uplink ran the backend, and the other three were a sender and two receivers. Only the net qube ran Linux 6.12.122, from the kernel-612 6.12.122-1 packages of the R4.3 current-testing repository, installed as a private VM kernel. The other three kept the default VM kernel. The logs use unique qube names of the test host. They end in `-net` for the net qube and `-a` for the sender. The names of the receivers end in `-b1` and `-b2`. All four qubes and the private kernel were removed afterwards, as the last line of each run log shows.
- Shipped build: the netback module of the kernel-612-modules 6.12.122-1 package. Its hash, `b775094e...`, is the same in the package check and in the running net qube.
- Test builds: the upstream v6.12.122 netback source, which the Qubes `stable-6.12` branch doesn't patch, built against the kernel-612-devel 6.12.122-1 package in the Qubes fc41 builder container. "Delay" adds a probe after the decrement ([ver612-widen.diff](logs/source/ver612-widen.diff)). Where the thread can be preempted, the probe waits 300 ms and counts the completion in `ver_delayed_cnt`. The wait either spins with `mdelay()` or sleeps with `msleep()`. If the queue's page is gone by then, the probe prints the `eu17v-612: queue ... unmapped before wake_up` line, and then the real wake-up runs. "Delay + fix" adds the RCU read-side section of the first proof's [fix.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e3799b0fff313b9169464cd3effb049a40a15831/proofs/torvalds__linux__xen-netback-zerocopy-teardown/harness/fix.patch), shown in [ver612-fix-vs-widen.diff](logs/source/ver612-fix-vs-widen.diff). "Fix" is that section alone. The module hashes are at the top of the routed run log.
- Disconnect cycles: the sender sends 25 UDP datagrams of 1,400 bytes to each receiver and unbinds its own netfront (`/sys/bus/xen/drivers/vif/unbind`). It waits 0.3 s, binds it again, and starts the next cycle 1.5 s later.
- Routed: the net qube routes as Qubes does. The inter-qube rows add the documented rule `nft add rule ip qubes custom-forward ip saddr <sender> ip daddr <receiver> accept` for both receivers. All routed disconnect runs use that rule.
- Bridged: the net qube puts the three vifs into a Linux bridge, `br0`. The guests get addresses in 192.168.77.0/24, and the sender has static neighbour entries for the receivers.

## Notes on the logs

- The bridged run log has two starts. In the first one, at 20:36:34, all three guests had the same MAC address, so the bridge dropped the frames. Its trace counts 5,000 completions in softirq, and its stack shows the drop in `br_handle_frame_finish()`. That start ended before any disconnect cycle. The second start, at 20:37:50, gives each guest its own MAC address and is the one in the table. The bridged trace file comes from it.
- The ping check of the bridge setup printed `BRIDGE_PING_FAIL` in every start. The UDP frames still crossed the bridge: the trace shows the RX thread of the receiving vif freeing them.
- Qrexec timed out after the net qube had died in the bridged sleep run, so the sender's log of that run is missing (`storm-a.txt` in its folder). The fault came within the first 11 s of the cycles.
- The `No such file or directory` line before each trace comes from removing a probe that didn't exist yet.
- The routed script writes the UDP helpers and the storm script into its work directory. The bridge script copies two of those helpers from there into its own sender.

## What wasn't covered

- A crash of unmodified code. No bridged disconnect cycle ran without the delay. The routed cycles without it didn't crash: 30 with CPU hogs and 30 with the fix alone.
- Open vSwitch, macvlan and tc ingress redirect. By source, an Open vSwitch port also consumes the packet in its receive handler (06 log), so it should behave like the bridge. None of them ran.
- Other kernels. The 6.12.118-1 and 6.12.120-2 packages ship the same function (disassembly in the package check), but nobody ran them. The 4.2 and 6.17 bounds come from source history only.

## Files

- [`logs/source/02-rpm-checks-612.log`](logs/source/02-rpm-checks-612.log): build configuration and disassembly of `xenvif_skb_zerocopy_complete()` in the 6.12.118-1, 6.12.120-2 and 6.12.122-1 packages.
- [`logs/source/05-commit-d2527ad3a9e1.patch`](logs/source/05-commit-d2527ad3a9e1.patch): the upstream commit that moved the copy, with the tags that contain it.
- [`logs/source/06-orphan-call-and-wakeup-history.log`](logs/source/06-orphan-call-and-wakeup-history.log): the copy in 6.12.122 and 6.18.68, the bridge and Open vSwitch handlers, the first releases of both commits, and the Qubes `stable-6.12` check.
- [`logs/source/ver612-widen.diff`](logs/source/ver612-widen.diff) and [`logs/source/ver612-fix-vs-widen.diff`](logs/source/ver612-fix-vs-widen.diff): the delay probe and the fix lines of the test builds.
- [`logs/bare-metal/l3-routing/ver612-suite.log`](logs/bare-metal/l3-routing/ver612-suite.log): every routed phase with its counts and first stacks.
- Routed traces: [local delivery](logs/bare-metal/l3-routing/trace-local.txt), [default firewall](logs/bare-metal/l3-routing/trace-fwd-default.txt), [inter-qube rule](logs/bare-metal/l3-routing/trace-fwd-allowed.txt).
- Routed cycles without a test build: the [log of the sender](logs/bare-metal/l3-routing/stock-storm.txt) and the [console of the net qube](logs/bare-metal/l3-routing/console-stock-storm.log).
- Routed delay and fix runs, each with the console and `dmesg` of the net qube, the probe parameters with any detector lines, and the log of the sender:
  - ver612-arm1-mdelay: [console](logs/bare-metal/l3-routing/ver612-arm1-mdelay/console-net.log), [dmesg](logs/bare-metal/l3-routing/ver612-arm1-mdelay/dmesg-net.txt), [parameters](logs/bare-metal/l3-routing/ver612-arm1-mdelay/params-and-dmesg-hits.txt), [sender](logs/bare-metal/l3-routing/ver612-arm1-mdelay/storm-a.txt)
  - ver612-arm1b-msleep: [console](logs/bare-metal/l3-routing/ver612-arm1b-msleep/console-net.log), [dmesg](logs/bare-metal/l3-routing/ver612-arm1b-msleep/dmesg-net.txt), [parameters](logs/bare-metal/l3-routing/ver612-arm1b-msleep/params-and-dmesg-hits.txt), [sender](logs/bare-metal/l3-routing/ver612-arm1b-msleep/storm-a.txt)
  - ver612-arm2-fix-mdelay: [console](logs/bare-metal/l3-routing/ver612-arm2-fix-mdelay/console-net.log), [dmesg](logs/bare-metal/l3-routing/ver612-arm2-fix-mdelay/dmesg-net.txt), [parameters](logs/bare-metal/l3-routing/ver612-arm2-fix-mdelay/params-and-dmesg-hits.txt), [sender](logs/bare-metal/l3-routing/ver612-arm2-fix-mdelay/storm-a.txt)
  - ver612-arm3-revert-mdelay: [console](logs/bare-metal/l3-routing/ver612-arm3-revert-mdelay/console-net.log), [dmesg](logs/bare-metal/l3-routing/ver612-arm3-revert-mdelay/dmesg-net.txt), [parameters](logs/bare-metal/l3-routing/ver612-arm3-revert-mdelay/params-and-dmesg-hits.txt), [sender](logs/bare-metal/l3-routing/ver612-arm3-revert-mdelay/storm-a.txt)
  - ver612-arm4-fix-only: [console](logs/bare-metal/l3-routing/ver612-arm4-fix-only/console-net.log), [dmesg](logs/bare-metal/l3-routing/ver612-arm4-fix-only/dmesg-net.txt), [parameters](logs/bare-metal/l3-routing/ver612-arm4-fix-only/params-and-dmesg-hits.txt), which is empty because this build has no probe, [sender](logs/bare-metal/l3-routing/ver612-arm4-fix-only/storm-a.txt)
- [`logs/bare-metal/l2-bridge/ver612-bridge.log`](logs/bare-metal/l2-bridge/ver612-bridge.log): both bridge starts with their counts, stacks and run summaries.
- Bridged trace: [trace-bridge-612.txt](logs/bare-metal/l2-bridge/trace-bridge-612.txt).
- Bridged delay and fix runs:
  - bridge-arm1-mdelay: [console](logs/bare-metal/l2-bridge/bridge-arm1-mdelay/console-net.log), [sender](logs/bare-metal/l2-bridge/bridge-arm1-mdelay/storm-a.txt)
  - bridge-arm1b-msleep: [console](logs/bare-metal/l2-bridge/bridge-arm1b-msleep/console-net.log), [sender](logs/bare-metal/l2-bridge/bridge-arm1b-msleep/storm-a.txt)
  - bridge-arm2-fix-mdelay: [console](logs/bare-metal/l2-bridge/bridge-arm2-fix-mdelay/console-net.log), [dmesg](logs/bare-metal/l2-bridge/bridge-arm2-fix-mdelay/dmesg-net.txt), [parameters](logs/bare-metal/l2-bridge/bridge-arm2-fix-mdelay/params-and-dmesg-hits.txt), [sender](logs/bare-metal/l2-bridge/bridge-arm2-fix-mdelay/storm-a.txt)
  - bridge-arm3-revert-mdelay: [console](logs/bare-metal/l2-bridge/bridge-arm3-revert-mdelay/console-net.log), [sender](logs/bare-metal/l2-bridge/bridge-arm3-revert-mdelay/storm-a.txt)
- Scripts:
  - [build_612.sh](scripts/build_612.sh): packages and test builds.
  - [run_bm_612.sh](scripts/run_bm_612.sh): routed runs and the UDP helpers.
  - [run_bm_612_bridge.sh](scripts/run_bm_612_bridge.sh): bridged runs.

<details><summary>Model for each step</summary>

Read from each session's transcript: every assistant message of a step came from the model named.

| Step | Model |
|---|---|
| Lead that the 6.12 package has the same code (source comparison, disassembly, build configuration) | Claude Opus 5.5 |
| Bare-metal runs, delay probe, build and run scripts, package checks | Gemini 4 Neon |
| Fix lines in the fix runs (the first proof's fix.patch) | Claude Opus 5.5 |
| Source check of the copy and of both commits (06 log), this page | Claude Opus 5.5 |
| Critique of the plan and the text of the follow-up mail | GPT 6.3 Astra |

</details>

Written with AI assistance: Gemini 4 Neon ran the 6.12 tests on bare metal, and Claude Opus 5.5 checked the source and wrote this page.
