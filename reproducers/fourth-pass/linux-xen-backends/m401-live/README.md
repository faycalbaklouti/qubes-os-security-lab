# `xen-netback` multicast race: crash reproducer for a throwaway NetVM

A qube can crash its NetVM kernel through a race in the multi-queue multicast code of `xen-netback`. These files reproduce the crash on an unpatched kernel in two throwaway qubes. The bug is fixed for users by [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) (11 December 2026), and the [advisory](../../../../advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md) has the details.

The run shows one guest-triggered NetVM **availability failure** in a dedicated test pair. It does **not** show kernel code execution, a dom0 escape, or the two other netback cases in the advisory, which were checked only in source and under ASan.

## Files and recorded runs

| File or trace | What it is |
|---|---|
| `m401_inject.c` | Guest module that runs the race |
| `m401_monitor.c` | NetVM module that reports the guest's VIF and its queues |
| `Makefile` | Builds both modules |
| [Trace 25](../../../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) | Before the fix, 2 December 2026: the NetVM kernel panics |
| [Trace 27](../../../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt) | After the fix, 3 December 2026: no crash |

The 2 December 2026 lab run used these exact three files. Trace 25 contains the first 88 lines of the 96-line console log, unedited. The last eight reboot lines are omitted because they contain the test qube's machine ID. The trace shows `m401_monitor` reporting a two-queue VIF, then the unpatched `6.18.64-1.qubes.fc41.x86_64` kernel reporting `list_del corruption`, `xenvif_tx_build_gops` and `Kernel panic - not syncing`.

<details><summary>SHA-256 of the lab log and published excerpt</summary>

```text
original lab log    56bb46ddb4ab110b461e0fac35426f5f3b23fd3c0114574f1ae8ff2d141c2d01
published excerpt   648a1e11f7014f4136a8f8f2c152a3fc0008fe97a153784aec3441c94a059851
```

</details>

Trace 27 records the same injector running against `xen-netback.ko` rebuilt with the split fixes `11328a` to `11328c`. The injector ran 10,000 rounds on each of the two queues and ended with `finished rc=0`, and the NetVM stayed up and answered ping.

We **retract** the earlier claim that a NetVM with the withdrawn Patch 16 completed **10,000 clean rounds**. The only "postfix" log for that patch records a monitor baseline, not completed rounds or a trace showing that the bug no longer fires. Trace 27 supersedes that log.

## Safety requirements

**This code can panic a NetVM kernel, on purpose.** Never run it in `dom0`, `sys-net`, `sys-firewall`, `sys-whonix`, or any qube that holds data or provides network service to important qubes. Use two *throwaway* qubes on an isolated test machine with a disposable snapshot: a guest and its NetVM, called `m401-test` and `m502-test` in the traces.

The test needs an administrator, matching kernel headers, and a 2-queue `xen-netback` on the backend. Without them, a run that doesn't panic proves nothing about safety.

## Reproduce the pre-fix crash, on an isolated test system only

1. Copy the three files in this folder to `/rw/home/user/m401/` in both throwaway qubes.
2. In **each** qube, build against its own running kernel. Don't build on the host:

   ```bash
   cd /rw/home/user/m401
   make -C /lib/modules/$(uname -r)/build M=$PWD modules
   ```

3. Check that the NetVM runs the *unpatched* `6.18.64-1.qubes.fc41.x86_64` kernel, then load `m401_monitor.ko` there.
4. Load `m401_inject.ko` with `iterations=10000` in the separate guest. **Expect the backend to crash.**
5. Capture the backend's serial console or kernel log from outside that qube, before it reboots.

The [pre-fix trace](../../../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) shows the expected result: `list_del corruption`, `kernel BUG at lib/list_debug.c:59!`, a call trace through `xenvif_tx_build_gops`, and `Kernel panic`.

## Test a fix

**Don't infer a fixed result from no crash alone.** A fix test needs all of these:

1. Install a backend kernel or module rebuilt from a patch that passed the kernel build, and check the checksum of the loaded module.
2. Boot a fresh throwaway backend with the *same* two-queue setup, and use the same injector.
3. Save **the full output of both qubes**. The guest must show `m401_inject: queue 0 sent=10000`, `queue 1 sent=10000` and `finished rc=0`.
4. Record that the backend stayed responsive and that ordinary networking still worked.

[Trace 27](../../../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt) is such a record for the split fixes.

The source files are GPL-2.0. There is no automatic test runner because one mistaken command against a production NetVM would cause an outage.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
