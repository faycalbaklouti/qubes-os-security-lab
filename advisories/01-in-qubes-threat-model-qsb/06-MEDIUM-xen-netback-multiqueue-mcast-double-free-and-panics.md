# A qube could crash its net qube through a race in xen-netback

A compromised qube could crash the net qube it is attached to. The qube races two transmit queues of the virtual network interface that it controls. The Linux driver `xen-netback` in the net qube then corrupts a kernel list and panics. That crosses the boundary between a qube and the kernel of its net qube. The precondition is a net qube that offers at least two queues per interface. `sys-firewall` and `sys-net` offer two by default, because they have 2 vCPUs. A live test on Qubes OS 4.3.2 showed the panic of a test net qube that ran the stock kernel `6.18.64-1.qubes`. It did not show code execution in the net qube or an escape to dom0.

[QSB-129][qsb129] of 11 December 2026 fixes this race. Two other candidate bugs in the same driver are described below. They were checked in the source and in test harnesses only, and no live effect is published for them.

## What to do

Update dom0 and restart it. [QSB-129][qsb129] ships the fix for XSA-546 in the Linux kernel packages installed in dom0, in these versions:

- `7.3.7-2`
- `6.18.66-2`
- `6.12.120-2`

By default a qube boots a kernel from the VM kernel packages installed in dom0. The driver with the bug runs in the net qube, not in dom0.

On 18 December 2026 the fixed kernels were still only in security-testing and current-testing. The stable current repository had affected kernels in all three series, the newest being 6.18.64-1, 7.3.5-1 and 6.12.118-1. current-testing also has the newer kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1. They are built from Linux 6.18.68, 7.3.9 and 6.12.122, which contain this fix and the fix for the hash cache panic described below. To install from security-testing, run `sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing` in dom0.

To see which VM kernel packages are installed, run `rpm -q kernel-qubes-vm kernel-latest-qubes-vm kernel-612-qubes-vm` in dom0. After the restart, `uname -r` inside each net qube shows the kernel it runs. If a net qube runs a kernel from its own distribution, for example a Fedora or Debian kernel installed inside it, it needs that distribution's update instead. QSB-129 says the same. If you use Anti Evil Maid, reseal your passphrase after the kernel update.

### Am I affected?

This read-only check inside `sys-firewall` or `sys-net` triggers no bug:

```bash
uname -r
nproc
cat /sys/module/xen_netback/parameters/max_queues \
    /sys/module/xen_netback/parameters/provides_xdp_headroom \
    /sys/module/xen_netback/parameters/hash_cache_size \
    /proc/sys/kernel/panic_on_oops
```

These settings match the reported prerequisites for the three code paths. They do not show that all three can be exploited live. The only published live trigger is the panic before the fix, in a dedicated pair of test qubes.

### Until the update is installed

Two module options may reduce the exposure of a net qube to the race and to the hash cache panic. They were not tested live as a workaround. They are `xen_netback.max_queues=1` and `xen_netback.hash_cache_size=0`. `xen-netback.ko` is a module (`CONFIG_XEN_NETDEV_BACKEND=m`), so the options take effect at module load. Add them from dom0 to the kernel options of each net qube, then restart that net qube. They gate the race at `xenbus.c:741` and the hash cache panic at `hash.c:90,101,125,455`.

No module parameter disables the XDP headroom loop. It needs a kernel patch. The comments in the block say the same with the labels of this audit.

```bash
# In dom0 — inspect current kernelopts first:
qvm-prefs sys-firewall kernelopts
qvm-prefs sys-net kernelopts

# Append load-time xen_netback.max_queues=1 xen_netback.hash_cache_size=0 (preserving existing options):
# - max_queues=1 gates M4-01 (single TX/RX queue per VIF) and M4-04
# - M4-03 (xdp-headroom=4096) is NOT disabled by module parameters and requires a kernel patch
```

The trade-off is that `xen_netback.max_queues=1` limits each guest VIF to a single TX/RX queue.

Earlier versions of this page claimed that `xen_netback.provides_xdp_headroom=0` disables the guest value `xdp-headroom`. A source audit on 2 December 2026 showed that this claim is false, and it is retracted. The option only controls whether the net qube advertises the feature. The driver still reads the value of the guest and accepts 4096.

<details>
<summary>Source lines behind this correction</summary>

The file is `drivers/net/xen-netback/xenbus.c`. There, `provides_xdp_headroom` only controls whether `feature-xdp-headroom` is advertised (`xenbus.c:1075`). `read_xenbus_frontend_xdp()` at `xenbus.c:398-414` is called unconditionally at lines `441` and `981`. It ignores `provides_xdp_headroom` and still accepts `xdp-headroom = 4096`.

</details>

No advisory in this repository is an official Qubes Security Bulletin. Nothing from this repository went to the Qubes or Linux security teams before it met full verification standards. This page claims no credit for XSA-546 and makes no claim about who reported XSA-546 or XSA-547.

| At a glance | Details |
|---|---|
| Affected | Net qubes that run a kernel older than the QSB-129 packages and offer at least two queues per interface, as they do by default. The live test ran `6.18.64-1.qubes.fc41.x86_64` in a test net qube. |
| Not affected | dom0. A default dom0 hosts no guest VIFs. |
| Fixed by | [QSB-129][qsb129] with the fix for [XSA-546][xsa546], for the race. |
| Upstream status | [`qubes-issues#11328`][issue] was closed as completed on 12 December 2026, after XSA-546 was applied in `qubes-linux-kernel`. [`qubes-linux-kernel#1427`][pr1427] was closed without a merge, and XSA-546 was applied directly instead. |
| Rating in this repository | MEDIUM. The file was renamed from `00d-CRITICAL` to `06-MEDIUM` on 12 December 2026. |

## Who is affected, and why it is in the threat model

Every networked qube of Qubes OS 4.3.2 connects to its upstream net qube through a virtual network interface. `xen-netback.ko` in the net qube's kernel serves that interface. In a default installation the net qubes are `sys-firewall`, `sys-net` and `sys-whonix`. The tested kernel was Linux `6.18.64-1.qubes`.

By default, `sys-firewall` and `sys-net` have these settings:

- 2 vCPUs, so `multi-queue-max-queues=2`
- `feature-xdp-headroom=1` and `feature-ctrl-ring=1` advertised
- `CONFIG_PANIC_ON_OOPS=y`, so `panic_on_oops=1`

A compromised networked qube can reach the code of all three defects in the kernel of its net qube. This crosses the isolation boundary between an unprivileged app qube or disposable and the ring-0 kernel of its net qube, on every default 2-vCPU installation of Qubes OS 4.3.2. That puts the multicast race inside the Qubes threat model, and QSB-129 covers it. The live test demonstrated that race. According to source analysis and test harnesses, the other two defects can at most hang or crash the net qube. On a default bare-metal installation dom0 is not affected, because it hosts no guest VIFs.

QSB-129 has the title "Use after free in Linux PV backends (XSA-544, XSA-546)". It describes the race in these words: "a qube with an attached net qube could attempt to attack its net qube". Its impact statement is: "If successfully exploited, this could allow the backend to be compromised, but the most probable outcome is a crash." This audit showed only the crash.

## The three defects

| Defect | Evidence | Upstream |
|---|---|---|
| The multicast list race | A live panic before the fix, and a live pass after it | XSA-546, fixed by QSB-129 |
| The XDP headroom loop | Source and ASan harness only. At most a hang of the net qube. | Not fixed in Linux mainline on 10 December 2026 |
| The hash cache panic | Source and ASan harness only. At most a crash of the net qube. | XSA-547, in Linux mainline and in Linux 6.18.68, 7.3.9 and 6.12.122. Not part of QSB-129. |

Older versions of this page rated the first defect CRITICAL and the other two HIGH.

Two related findings were moved to folder 02 after the hostile review. They are in the teardown of `xen-pciback` and in `xen-scsiback`, which a default Qubes installation does not use.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| The race panics an unpatched net qube | Shown live on stock `6.18.64-1.qubes.fc41.x86_64` ([Trace 25][trace25]). |
| This repository's split patches stop the panic | Shown live on 3 December 2026 ([Trace 27][trace27]): 2 x 10,000 two-queue rounds passed cleanly. |
| The race can corrupt memory beyond the list check | Source analysis and a standalone ASan/TSan model ([Trace 19][trace19]). Not shown live. |
| The XDP headroom loop | Verified with an ASan/UBSan harness on the real source. No live trigger. |
| The hash cache panic | Verified with an ASan/UBSan harness on the real source. No live trigger. |
| Ring-0 code execution, controlled memory reclamation, an escape to dom0 | Not demonstrated. |

The demonstrated impact is a loss of availability of the net qube. It is not remote code execution and not a dom0 escape.

## How the bugs work

### The multicast list race

`xenvif_mcast_add()` and `xenvif_mcast_del()` add and remove multicast addresses. They change a list and a counter that all queues of a VIF share, with no locking. They rely on an obsolete comment from the single-queue days, which claims that the NAPI poll serializes the callers.

Multi-queue `xen-netback` registers an independent NAPI instance per queue. The transmit path dispatches the multicast add and delete requests unconditionally, even when the guest set `request-multicast-control=0`. The fix for CVE-2026-100081 / XSA-527, commit `34f0f63`, missed this. The functions and lines are listed in the fold "Code locations" under "Disassembly and test harnesses".

<details>
<summary>Why both queues can run at the same time on a default 2-vCPU net qube</summary>

The hostile verifier checked the interrupt affinity.

Without `irqbalance`, the default split event channels bind `q0-tx=CPU0, q0-rx=CPU1, q1-tx=CPU0, q1-rx=CPU1`. That happens to serialize the TX NAPIs of the default Linux `xen-netfront` on CPU 0.

`connect_data_rings()` at `xenbus.c:903-916` lets any unprivileged guest request a single combined `event-channel` per queue instead. The guest asks for it in its own XenStore frontend directory, which it can write: `/local/domain/<domid>/device/vif/0/queue-{0,1}`, with permissions `n<domid>,r<backend>`.

With 1 IRQ per queue, `select_target_cpu()` at `events_base.c:1824-1845` pins `queue-0` to CPU 0 and `queue-1` to CPU 1, deterministically. `xenvif_poll` then really runs on both CPUs at once, on a default 2-vCPU `sys-firewall` or `sys-net`.

</details>

<details>
<summary>What the source analysis says about memory corruption and the entry limit</summary>

The entries live in the `kmalloc-64` cache: `sizeof(struct xenvif_mcast_addr) == 40`.

Double free and use after free. Two concurrent `MCAST_DEL` requests on the same node can both pass `__list_del_entry_valid_or_report()` before either writes `LIST_POISON2`. Each then queues `kvfree_call_rcu()`, into distinct per-CPU RCU bulk-free caches (`krcp`). Two concurrent requests on adjacent nodes, `MCAST_DEL(A) + MCAST_DEL(B)`, pass `DEBUG_LIST` cleanly. They leave `head->next == B` and `head->prev == A`, and both nodes are freed. That is a genuine use after free in `kmalloc-64`, for reads and writes.

Any race timing that `CONFIG_DEBUG_LIST=y` catches triggers an instant `BUG()` in ring 0. Under `CONFIG_PANIC_ON_OOPS=y` that is a kernel panic. The live test showed this panic.

The entry limit. The hostile verifier corrected an earlier description. An underflow of `fe_mcast_count` from `0` to `0xFFFFFFFF` wraps back to `0` on the next `MCAST_ADD`, so it does not bypass the limit permanently. The real permanent bypass of `vif->fe_mcast_count == XEN_NETBK_MCAST_MAX` (`64`) needs two concurrent `MCAST_ADD` calls at `fe_mcast_count == 63`. Both evaluate `63 == 64` as false and increment `63 -> 64 -> 65`. The counter overshoots `64` for good (`63 -> 65`), which allows unbounded `kmalloc-64` allocations, up to about 4.29 billion entries.

</details>

### The XDP headroom loop

The driver reads the XenStore key `xdp-headroom`, which the guest can write, on connect and again live when the guest reconfigures. It clamps the value only to the maximum `0x7FFF = 32767`. It does not clamp it below the page size, `4096`.

Only the value `xdp-headroom == 4096` triggers the loop:

1. The receive path starts a data slot at `offset = 4096`.
2. The next chunk size is the smaller of the fragment length and `4096 - offset`, which is 0.
3. The receive loop never finishes, because the remaining length never decreases. The loop runs in the kernel thread `vifX.Y-qN-guest-rx`. It issues grant-copy hypercalls every 64 iterations and never checks whether it should stop.
4. The guest disconnects, or `qvm-kill` runs. The disconnect path then tries to stop the thread from `xenwatch`, while it holds `xenwatch_mutex`. That deadlocks all XenBus operations in `sys-firewall` or `sys-net` permanently.

The values `4097..32767` do not cause memory corruption or an infinite loop. The unsigned wraparound in C is clamped to `frag_len`. Xen then safely rejects the copy operation `GNTTABOP_copy` with `GNTST_bad_copy_arg`. The result is a harmless packet drop.

The value `xdp-headroom == 4095` has a different effect. It makes the driver severely underestimate the RX ring slots that are required.

### The hash cache panic

When the control ring goes away, the driver clears the hash state only when a control-ring interrupt was bound (`vif->ctrl_irq != 0`). Even then it never resets the hash algorithm, flags or size. The VIF object stays alive across guest reconnects (`online=1`). So a guest can do this:

1. Connect with `ctrl-ring-ref` and enable Toeplitz IPv4 hashing.
2. Disconnect, delete `ctrl-ring-ref`, and reconnect with `multi-queue-num-queues >= 2`. Now `ctrl_irq == 0`.
3. Trigger one IPv4 packet, so that the queue selection fills the hash cache (`vif->hash.cache.count >= 1`).
4. Disconnect. Because `ctrl_irq == 0`, the hash state is not cleared.
5. Reconnect with `ctrl-ring-ref`. The hash setup immediately executes `BUG_ON(vif->hash.cache.count)`, a `ud2` instruction.

Under `panic_on_oops=1` that is an instant full kernel panic of the net qube. The path also leaks slab memory of `struct xenvif_hash_cache_entry` if the VIF is removed while `ctrl_irq == 0`.

The network core skips the driver's queue selection when the device has one transmit queue. So the panic requires `multi-queue-num-queues >= 2` on reconnect. Net qubes with 1 vCPU and `max_queues=1` are not affected.

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine. The traces do not record whether KSM was on. |
| Xen | `xen-hypervisor-4.19.6-6.fc41.x86_64` |
| Kernel of the test net qube | `6.18.64-1.qubes.fc41.x86_64` |

The live parameters of `sys-firewall` and `sys-net` were inspected too:

- `max_queues=2`
- `provides_xdp_headroom=Y`
- `feature-ctrl-ring=1`
- `panic_on_oops=1`

### The live panic before the fix

The test used an isolated pair of test qubes: a guest and its net qube, which ran the stock kernel. A purpose-built module in the guest raced two TX queues with combined event channels. The net qube's unpatched kernel panicked with a `list_del` corruption report:

```text
[   64.745501] list_del corruption, ffff888011cad440->prev is LIST_POISON2 (dead000000000122)
[   64.749453] kernel BUG at lib/list_debug.c:59!
[   64.754917] RIP: 0010:__list_del_entry_valid_or_report+0x92/0xe0
[   64.766320]  xenvif_tx_build_gops.constprop.0+0x58b/0x8f0 [xen_netback]
[   64.766993]  xenvif_tx_action+0x67/0xf0 [xen_netback]
[   64.767605]  xenvif_poll+0x2b/0x80 [xen_netback]
[   64.980843] Kernel panic - not syncing: Fatal exception in interrupt
```

The full kernel log is [Trace 25][trace25]. The [source and safety notes][m401notes] describe the test module.

### The live test after the fix

On 3 December 2026 the three split patches were compiled into `xen-netback.ko` and tested live on the same pair of qubes. [Trace 27][trace27] records the checksum of the module and these results:

| Check | Result |
|---|---|
| Guest injector | `queue 0 sent=10000`, `queue 1 sent=10000`, `finished rc=0` |
| Monitor module in the net qube, unmodified | `m401_monitor count=0` |
| Ordinary networking | 3/3 ICMP replies |

### Disassembly and test harnesses

The driver module of the live `6.18.64-1.qubes` kernel was disassembled with `objdump`. Standalone harnesses were run under ASan, UBSan, TSan and LSan. They are a separate user-space model, recorded in [Trace 19][trace19]. Each harness fails before the fix and passes after it.

<details>
<summary>What the disassembly and the harnesses showed, defect by defect</summary>

The race:

- In the disassembly, `xenvif_tx_build_gops.constprop.0` (`0x3012..0x3101`) confirms zero locking.
- Before the fix, the harness fails with the ASan report `heap-use-after-free in list_del_rcu / xenvif_mcast_del`.
- After the fix, it passes under ASan/UBSan and TSan, with 0 races, 0 double-frees and the exact count.

The XDP headroom loop:

- In the disassembly, `read_xenbus_frontend_xdp.isra.0` (`0x48e4..0x48f4`) confirms the clamp: `cmp $0x7fff, %ax; cmova %edx, %eax; mov %ax, 0x2a(%rbx)`.
- Before the fix, the harness catches the infinite loop at `xdp-headroom == 4096`.
- After the fix, it passes cleanly under Clang ASan/UBSan/unsigned-integer-overflow.

The hash cache panic:

- The disassembly confirms `xenvif_disconnect_ctrl` at `0x74da..0x7538` and `xenvif_deinit_hash` at `0x87a0..0x87b8`. It also confirms the `ud2` of the `BUG_ON` in `xenvif_init_hash`, at `0x8781`.
- Before the fix, the harness hits `BUG_ON(vif->hash.cache.count == 1)` and a 64-byte LSan leak.
- After the fix, it passes with 0 `BUG_ON` and 0 leaks.

</details>

The harness sources are in [`reproducers/fourth-pass/`](../../reproducers/fourth-pass/):

- `test_m4_01_netback_mcast_race.c`
- `test_m4_03_netback_xdp_headroom.c`
- `test_m4_04_netback_hash_cache_bugon.c`

<details>
<summary>Code locations in Linux 6.18.63 and the live 6.18.64-1.qubes kernel</summary>

The race:

- `drivers/net/xen-netback/netback.c:842-881`: `xenvif_mcast_add`, `xenvif_mcast_del`
- `netback.c:974-996`: `xenvif_tx_build_gops`, which dispatches `XEN_NETIF_EXTRA_TYPE_MCAST_{ADD,DEL}`
- `common.h:225-231, 285-286`: the shared list `vif->fe_mcast_addr` and counter `vif->fe_mcast_count`
- `interface.c:726`: `netif_napi_add`, one `struct napi_struct` per queue
- `xenbus.c:903-916`: `connect_data_rings`, the selection of a combined event channel

The XDP headroom loop:

- `drivers/net/xen-netback/xenbus.c:398-414, 440-443`: `read_xenbus_frontend_xdp`, which clamps to `XEN_NETIF_MAX_XDP_HEADROOM` and not below `XEN_PAGE_SIZE`. The live re-read happens via `XenbusStateReconfiguring`.
- `rx.c:42-56, 355-435, 461-487`: `xenvif_rx_data_slot`, `xenvif_rx_next_chunk` and `xenvif_rx_skb`. The loop calls `gnttab_batch_copy` every 64 iterations and never checks `kthread_should_stop`. `xenvif_update_needed_slots` is the slot estimate that `4095` breaks.
- `interface.c:673-676`: `xenvif_disconnect_queue`, which calls `kthread_stop_put(queue->task)` under `xenwatch_mutex`

The hash cache panic:

- `drivers/net/xen-netback/interface.c:817-830`: `xenvif_disconnect_ctrl`, which calls `xenvif_deinit_hash` only when `vif->ctrl_irq != 0`
- `hash.c:245-288, 453-467`: the `BUG_ON` in `xenvif_init_hash`, and `xenvif_deinit_hash` (`hash.c:464-467`), which leaves `vif->hash.alg`, `vif->hash.flags` and `vif->hash.size` as they were. `xenvif_select_queue` fills the cache.
- `xenbus.c:250-280, 451-452, 684-724`
- `net/core/dev.c:4702-4706`: `netdev_core_pick_tx`, which skips `ndo_select_queue` when `dev->real_num_tx_queues == 1`

</details>

## The fix

### In Qubes and in Linux

A [cross-check][mainline] on 10 December 2026 found two of the three fixes in the mainline tree of Linus Torvalds. The tree was `torvalds/linux.git`, whose master branch was at `07aa4b02beee` on 9 December 2026.

| Defect | Fix in Linux mainline |
|---|---|
| Race | XSA-546, commit `eefd1a52182c`: `xen-netback: serialise multicast filter list updates across queues`, with `Cc: stable` |
| Hash cache panic | XSA-547, commit `d369d8cad458`: `xen-netback: reset the hash configuration when the control ring goes away`, with `Cc: stable` |
| XDP headroom loop | None. The bound on `xdp-headroom` remains unpatched upstream. |

On 10 December 2026 neither XSA commit was in `v6.18.66` or `v6.18.67`. The `stable-6.18` branch of qubes-linux-kernel was then based on those releases. Following the pull request [`qubes-linux-kernel#1427`][pr1427], marmarek applied XSA-546 directly to three branches of that repository:

| Branch | Commit | Package |
|---|---|---|
| `main` | `ecc055857f` | `7.3.7-2` |
| `stable-6.18` | `57f9b7d155` | `6.18.66-2` |
| `stable-6.12` | `d5af5f4db6` | `6.12.120-2` |

XSA-547 is a denial of service only and is not part of QSB-129. Of the two netback fixes, only XSA-546 was applied in the three QSB-129 packages, so a net qube on any of them, such as 6.18.66-2, still has the hash cache panic. The fix for XSA-547 came with the normal Linux `stable` updates instead. [Linux 6.18.68][cl61868], released on 14 December 2026, contains both fixes. On 15 December 2026 the `stable-6.18` branch of qubes-linux-kernel moved to 6.18.68, and the package 6.18.68-1 was in current-testing. Linux [7.3.9][cl739] and [6.12.122][cl612122] contain both fixes too, and their packages 7.3.9-1 and 6.12.122-1 were also in current-testing that day. On 18 December 2026 all three were still only in current-testing. Until a net qube runs such a kernel, the module options under "Until the update is installed" are the candidate mitigation for the hash cache panic. They were not verified by a live run.

### The split patches in this repository

Three standalone patches for Linux 6.18.65 are in [`patches/verified/linux-kernel/`][patchindex], with the index and the logs:

| Patch | What it fixes |
|---|---|
| [`11328a`][p11328a] | The race. It adds RCU and spinlock synchronization for the multicast list. |
| [`11328b`][p11328b] | The XDP headroom bounds. |
| [`11328c`][p11328c] | The teardown of the hash cache. |

Each was built into `xen-netback.ko` by Kbuild with `-Werror`. Each went from failing to passing in ASan/UBSan harnesses on the real source, and passed the hostile review.

`11328a` preserves the lockless RCU read path. It balances the writer and teardown locks on every return. It survived the real two-queue guest trigger in [Trace 27][trace27], with the guest completion, the backend health and ordinary networking captured.

The parts `11328b` and `11328c` were sent as a hardening RFC to netdev and xen-devel on 11 December 2026 ([message][rfc]). A [reply][rfcreply] to the netdev bot on patch 1/2 followed on 12 December 2026.

[Advisory 39](../02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) has later fixes for `xen-netback`, for the control ring and the Toeplitz hash mapping.

### The withdrawn patch 16

Do not apply the [old patch 16][patch16], `16-linux-xen-netback-mcast-xdp-hash-fixes.patch`. It deleted `common.h`, deadlocked readers and clamped the headroom wrongly. Its SHA-256 is `0bd498996605dcf22b55b26c764dee4d2c58161eb91c901e6ce24fdf39e3540a`. The [archived original][patch16orig] is kept for the record.

For patch 16, the “10,000 clean post-fix rounds” statement is withdrawn. The only stored log after that fix was `m4-01-postfix-clean.txt` of 2 December. It held a single baseline line of the monitor, `[  176.337496] m401_monitor: baseline dev=vif109.0 domid=109 count=0 tx_queues=2`. It did not show 10,000 rounds, a completed injector or a live negative regression. Patch 16 was never a fix verified live.

## Code execution: what was checked

The live test showed a crash of the net qube and no code execution. The disassembly of three builds of `xen-netback.ko` found no dynamic indirect calls or jumps in the 24 to 26 functions it examined in each. Before the fix, the hardened list check (`CONFIG_LIST_HARDENED`) ends in a deterministic `ud2` trap. The analysis classifies the defects as Class A1 / Class C, with `PC_CONTROLLED = 0` before and after the fix. This does not rule out a compromise of the backend, which QSB-129 allows for.

<details>
<summary>What the analysis checked</summary>

Three compiled `xen-netback.ko` binaries were disassembled. Across the `24` to `26` functions for multicast, RX/XDP headroom and the Toeplitz hash, the disassembly proves `0` dynamic indirect calls and `0` dynamic indirect jumps.

DWARF data and `kvfree_call_rcu` were inspected for the unusual mechanism `M5` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md)). `kfree_rcu(mcast, rcu)` passes the compile-time byte offset `+0x10 < 4096` and never calls `rcu.func` as a function pointer.

With `CONFIG_LIST_HARDENED=y`, `__list_del_entry_valid_or_report` executes a deterministic `ud2` (`0f 0b`) trap in static `.text`. The trap comes before any write to `next->prev` or `prev->next`, so `PC_CONTROLLED = 0`.

With `11328a` to `11328c` applied, `2,000` concurrent `pc_guard` rounds and the bounds tests for XDP and Toeplitz pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-03-11328-netback.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-03-11328-netback.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live panic before the fix | [Trace 25][trace25] |
| Live test after the fix | [Trace 27][trace27] |
| Standalone model | [Trace 19][trace19] |
| First report of the findings | [hunt result][hunt] |
| Hostile verifier | [verdict][verdict] |
| Ledger | [fourth-pass ledger][ledger] |
| Qubes bulletin | [QSB-129][qsb129] |
| Xen advisory | [XSA-546][xsa546] |

The hostile verifier gave one verdict per defect. It places all three in `01-in-qubes-threat-model-qsb`.

- The race: `CONFIRMED_WITH_CORRECTIONS`
- The XDP headroom loop: `CONFIRMED_WITH_NUANCE`
- The hash cache panic: `CONFIRMED_WITH_CORRECTION`

QSB-129 covers advisories of the Xen Project. XSA-546 credits Jiwoo Kim. The advisory says that its issue "was (also) reported in public".

[qsb129]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt
[xsa546]: https://xenbits.xen.org/xsa/advisory-546.html
[issue]: https://github.com/QubesOS/qubes-issues/issues/11328
[pr1427]: https://github.com/QubesOS/qubes-linux-kernel/pull/1427
[cl61868]: https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.18.68
[cl739]: https://cdn.kernel.org/pub/linux/kernel/v7.x/ChangeLog-7.3.9
[cl612122]: https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.12.122
[rfc]: https://lore.kernel.org/all/179702565712.2219494.5777281738138446436@proton.me/
[rfcreply]: https://lore.kernel.org/all/179705559329.2698305.13793904024539925263@proton.me/
[mainline]: ../../verification/verified-patches/linux-upstream-mainline-2026-12-10.md
[trace19]: ../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt
[trace25]: ../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt
[trace27]: ../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt
[m401notes]: ../../reproducers/fourth-pass/linux-xen-backends/m401-live/README.md
[patchindex]: ../../patches/verified/linux-kernel/README.md
[p11328a]: ../../patches/verified/linux-kernel/11328a-linux-xen-netback-mcast-locking.patch
[p11328b]: ../../patches/verified/linux-kernel/11328b-linux-xen-netback-xdp-headroom-bounds.patch
[p11328c]: ../../patches/verified/linux-kernel/11328c-linux-xen-netback-hash-safety.patch
[patch16]: ../../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch
[patch16orig]: ../../patches/fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch
[hunt]: ../../verification/adversarial-review/fourth-pass/w1-m4-kernel-backends-result.json
[verdict]: ../../verification/adversarial-review/fourth-pass/v-w1-m4-kernel-verdict.json
[ledger]: ../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md

Models used: finding and verification by Gemini 4 Neon, as the [fourth-pass ledger][ledger] records. Text by Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
