# M4-01: bounded live crash reproducer for a **disposable** NetVM

This directory contains the exact `m401_inject.c`, `m401_monitor.c`, and `Makefile` from the 2 December 2026 AWS lab run. The **verbatim pre-fix kernel panic excerpt** is in [Trace 25](../../../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt). It comprises the first 88 unedited console lines of the 96-line lab log; the last eight reboot lines were not published because they include the test VM's machine ID. Original lab log SHA-256: `56bb46ddb4ab110b461e0fac35426f5f3b23fd3c0114574f1ae8ff2d141c2d01`; published excerpt SHA-256: `648a1e11f7014f4136a8f8f2c152a3fc0008fe97a153784aec3441c94a059851`. The trace includes `m401_monitor` reporting a two-queue VIF and the unpatched `6.18.64-1.qubes.fc41.x86_64` kernel reporting `list_del corruption`, `xenvif_tx_build_gops`, and `Kernel panic - not syncing`.

**Bounded result:** This demonstrates one guest-triggered NetVM **availability failure** (`M4-01`) in a dedicated lab pair. It does **not** prove kernel code execution, a dom0 escape, the `M4-03` or `M4-04` cases, or that the proposed patch is safe. The earlier statement that a patched NetVM completed **10,000 clean rounds is retracted**: the available “postfix” log records only a monitor baseline, not completed rounds or a negative packet/bug trace. A new, reproducible post-fix kernel run is required.

## Safety requirements

**This code intentionally can panic a NetVM kernel.** Never run it in `dom0`, `sys-net`, `sys-firewall`, `sys-whonix`, or any VM containing data or providing network service to important qubes. Use two *throwaway* VMs, for example `m401-test` (guest) → `m502-test` (NetVM), on an isolated test machine with a disposable snapshot. The test requires an administrator, matching kernel headers, and a 2-queue `xen-netback` on the backend. If these conditions are not met, a non-panic result is not proof of safety.

## Reproduce the **pre-fix** observation on an isolated test system only

Stage the three files in this folder as `/rw/home/user/m401/` in both disposable VMs. Inside **each** VM, compile against its own running kernel (do not build on the host):

```bash
cd /rw/home/user/m401
make -C /lib/modules/$(uname -r)/build M=$PWD modules
```

Check the backend kernel is the *unpatched* `6.18.64-1.qubes.fc41.x86_64` in the isolated `m502-test`, then load `m401_monitor.ko` there. Load `m401_inject.ko` with `iterations=10000` in the separate `m401-test` guest; **expect the backend to crash**. Capture the *backend's* serial console/kernel log outside that VM before reboot. The [original pre-fix trace](../../../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) shows the expected `list_del corruption`, `kernel BUG at lib/list_debug.c:59!`, `xenvif_tx_build_gops` call trace, and `Kernel panic`.

**Do not infer a fixed result from no crash alone.** For a fix test, install a rebuilt backend kernel/module from a patch that has passed the kernel build, verify the loaded module's checksum, boot a fresh disposable backend, use the *same* two-queue setup and injector, save **both guests' full output** including `m401_inject: queue 0 sent=10000`, `queue 1 sent=10000`, `finished rc=0`, and record that the backend remained responsive and ordinary networking still worked. No such post-fix record is published yet.

The source files are GPL-2.0 and deliberately have no automatic test runner: a mistaken one-command invocation against a production NetVM would cause a real service outage.
