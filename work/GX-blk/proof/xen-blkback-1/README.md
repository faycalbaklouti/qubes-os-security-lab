# xen-blkback 1/1: mark a ring active only after it was set up

A frontend that says Initialised (3) without publishing `event-channel`/`ring-ref`, or with a ring-ref that cannot be
mapped, makes xen-blkback in the backend domain hit `WARN_ON(i != XEN_BLKIF_REQS_PER_PAGE * blkif->nr_ring_pages)` in
`xen_blkif_disconnect()` (a crash with `panic_on_warn`). Stock: `WARNING: drivers/block/xen-blkback/xenbus.c:338`.
Patched: the same `xenbus_dev_fatal` error is logged, no WARNING, and the backend device still detaches and serves a
normal attach afterwards.

Evidence tier: live, bare metal. xen-blkback runs in the throwaway storage qube `e2e-gx-blkb` (never dom0). The
misbehaving frontend is simulated by `xenstore-write` as root in `e2e-gx-blkf`, on its own `device/vbd/51840` nodes.

Change from the test plan: the plan said to boot the frontend qube with `module_blacklist=xen_blkfront`, but a Qubes
qube's own root disk (`xvda`) needs xen-blkfront, so that qube would not boot. Instead
`echo 0 > /sys/bus/xen/drivers_autoprobe` in the frontend qube before `qvm-block attach` leaves just the new
`vbd-51840` without a driver (frontend state stays 1, backend reaches InitWait 2), which gives the same control.
The warning line is xenbus.c:338 as the plan said.

## Result

| Kernel in `e2e-gx-blkb` | Trigger | Backend console |
|---|---|---|
| stock | no `event-channel`, state 3 | `22 reading .../event-channel`, then `WARNING: drivers/block/xen-blkback/xenbus.c:338 at xen_blkif_disconnect+0x29a/0x2d0` |
| patched | same | `22 reading .../event-channel` only, 0 WARNING lines |
| stock | `ring-ref 999999`, `event-channel 1`, state 3 | `2 mapping ring-ref port 1`, then the same WARNING at xenbus.c:338 |
| patched | same | `2 mapping ring-ref port 1` only; detach OK, backend device gone, normal attach + read OK, kmemleak 0 |

## Commands (`scripts/gx-blk.sh blkback1 <label>`, `scripts/blkback1b.sh <label>`)

```
qvm-run -u root -p e2e-gx-blkf 'echo 0 > /sys/bus/xen/drivers_autoprobe'
qvm-block attach e2e-gx-blkf e2e-gx-blkb:loop0             # backend state 2, frontend state 1, no driver bound
qvm-run -u root -p e2e-gx-blkf 'xenstore-write device/vbd/51840/state 3'
# second variant:
qvm-run -u root -p e2e-gx-blkf 'xenstore-write device/vbd/51840/ring-ref 999999 device/vbd/51840/event-channel 1 device/vbd/51840/state 3'
```

## Stock (`logs/blkback1-stock/console-e2e-gx-blkb.log`, fresh untainted boot)

```
[   22.028965] vbd vbd-1652-51840: 22 reading /local/domain/1652/device/vbd/51840/event-channel
[   22.029394] ------------[ cut here ]------------
[   22.029406] WARNING: drivers/block/xen-blkback/xenbus.c:338 at xen_blkif_disconnect+0x29a/0x2d0 [xen_blkback], CPU#1: xenwatch/66
[   22.029525] CPU: 1 UID: 0 PID: 66 Comm: xenwatch Not tainted 7.4.0-rc6-gxnkstock #1 PREEMPT(full)
[   22.029540] RIP: 0010:xen_blkif_disconnect+0x29a/0x2d0 [xen_blkback]
[   22.029708] Call Trace:
[   22.029728]  xenwatch_thread+0x92/0x1c0
```
The kernel Qubes ships (`6.18.64-1.qubes.fc41`) gives the same warning at xenbus.c:337
(`logs/precheck-distro-kernel/blkback-blkb-dmesg.txt`).

## Patched (`logs/blkback1-patched/`, `logs/blkback1b-patched/`)

```
[   26.244253] vbd vbd-1696-51840: 22 reading /local/domain/1696/device/vbd/51840/event-channel
e2e-gx-blkb console: 0 BUG/WARNING/Oops/panic lines

[   62.328397] vbd vbd-1696-51840: 3 mapping in shared page 999999 from domain 1696
[   62.333351] vbd vbd-1696-51840: 2 mapping ring-ref port 1
detach rc=0
no vbd backend devices left
xvdi 202:128  0  64M  0 disk
read-ok
unreferenced objects: 0
```
The XSA-544 `device_ref` put in `xen_blkif_disconnect()` sits after the per-ring loop, so it still runs for a ring that
stays inactive; the backend device was released on detach ("no vbd backend devices left").

## Not covered
Multi-queue frontends that fail on a later ring (only ring 0 was used: the hand-written frontend offers no
`multi-queue-num-queues`), and a backend in dom0 (deliberately not tested on the shared host).
## Test setup (shared by the three blk proofs)

| Item | Value |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0) |
| Qubes | two throwaway AppVMs from `fedora-44-xfce`, PVH, 1200 MB, 2 vCPUs, no network: `e2e-gx-blkb` (storage/backend qube) and `e2e-gx-blkf` (frontend qube). Both removed after the run. |
| Stock kernel | `7.4.0-rc6-gxnkstock` = torvalds/linux `c7e6e95444f8ce006354c276220cbcf1948d086a` (current master on 12 Dec; already contains both XSA-544 fixes, d03e35d8317a and 9a4a429a9682) |
| Patched kernel | `7.4.0-rc6-gxnkpatched` = `d6c58c1e348661eaee7801c45b444697946e2ab8` = stock + the seven GX RFC patches (blkfront 1/2 and 2/2, blkback 1/1, netfront, netback, x86/xen, gntalloc). Only the blk patches touch the code these tests exercise. |
| Config | Qubes kernel config (`qubes-linux-kernel` e5a69ec5ac2d) + DEBUG_VM, KPROBES, DEBUG_KMEMLEAK, PAGE_OWNER; `xen-blkfront`/`xen-blkback` as modules. KASAN is off: the KASAN builds do not boot as Xen guests (early triple fault in `xen_pvh_init`), see `GX-kernels/READY`. Built by GX-misc (`build_nk.sh`). |
| Device | `/home/user/disk.img` (64 MiB) on `/dev/loop0` in `e2e-gx-blkb`, exported by Qubes as `e2e-gx-blkb:loop0`, attached with `qvm-block attach e2e-gx-blkf e2e-gx-blkb:loop0` (shows up as `xvdi`, vdev 51840). Qubes marks this backend untrusted (`trusted = "0"`), so blkfront uses bounce buffers. |
| Driver script | `scripts/gx-blk.sh` (dom0): `boot`, `regression`, `blkfront1`, `blkfront2`, `blkback1` cases; console logs are sliced from `/var/log/xen/console/guest-<qube>.log` per case. |

Normal-use regression (`gx-blk.sh regression <label>`, both qubes on the same kernel) on stock and on patched:
attach, `mkfs.ext4`, write 32 MiB of random data, `sha256sum`, unmount, detach, re-attach, `sha256sum -c` (OK),
grow the backing file to 96 MiB with `losetup -c` while attached (frontend logs `Setting capacity to 196608`), shrink back,
detach; `qvm-block attach --persistent`, shut down and start the frontend qube with the device attached, `sha256sum -c` (OK),
unassign and detach. Both runs: data OK, 0 BUG/WARNING/Oops lines in either console log
(`logs/regression-stock/`, `logs/regression-patched/`).
