# xen-blkfront 1/2: do not set up the rings of a closed device again

A block backend in another qube can crash the frontend qube's kernel by writing its own xenbus state node twice:
Closing (5), then Connected (4). Stock: `kernel BUG at drivers/block/xen-blkfront.c:1903!` (`BUG_ON(info->nr_rings)` in
`negotiate_mq()`), kernel panic, domain crashed. Patched: no BUG, the frontend qube keeps running, the device stays closed.

Evidence tier: live, bare metal. The misbehaving backend is simulated by two `xenstore-write` commands run as root
inside the throwaway backend qube on its own backend nodes (a qube that exports a block device controls these nodes).

## Result

| Kernel in `e2e-gx-blkf` | Frontend after `state 5`, `state 4` | Console |
|---|---|---|
| stock `7.4.0-rc6-gxnkstock` | crashed (`xl` state `--psc-`) | `kernel BUG at drivers/block/xen-blkfront.c:1903!` ... `Kernel panic - not syncing: Fatal exception` |
| patched `7.4.0-rc6-gxnkpatched` | alive, `device/vbd/51840/state` stays 6, `xvdi` 0 B | 0 BUG/WARNING/Oops lines |

## Commands (dom0, `scripts/gx-blk.sh blkfront1 <label>`)

```
qvm-block attach e2e-gx-blkf e2e-gx-blkb:loop0          # xvdi appears, 64M
FID=$(xl domid e2e-gx-blkf)
qvm-run -u root -p e2e-gx-blkb "xenstore-write backend/vbd/$FID/51840/state 5; sleep 1; xenstore-write backend/vbd/$FID/51840/state 4"
```

## Stock (`logs/blkfront1-stock/console-e2e-gx-blkf.log`)

```
[   32.577197] kernel BUG at drivers/block/xen-blkfront.c:1903!
[   32.577211] Oops: invalid opcode: 0000 [#1] SMP NOPTI
[   32.577221] CPU: 0 UID: 0 PID: 66 Comm: xenwatch Not tainted 7.4.0-rc6-gxnkstock #1 PREEMPT(full)
[   32.577235] RIP: 0010:negotiate_mq+0x352/0x570 [xen_blkfront]
[   32.577375] Call Trace:
[   32.577384]  talk_to_blkback+0xa6/0x990 [xen_blkfront]
[   32.577405]  blkback_changed+0x55/0x137 [xen_blkfront]
[   32.577414]  xenwatch_thread+0x92/0x1c0
[   32.578088] Kernel panic - not syncing: Fatal exception
```
Line 1903 of the base is `BUG_ON(info->nr_rings);` in `negotiate_mq()`. The same crash reproduces on the kernel Qubes
ships today (`6.18.64-1.qubes.fc41`, line 1904 there; `logs/precheck-distro-kernel/blkfront1-blkf-console.txt`).

## Patched (`logs/blkfront1-patched/`)

```
4            <- backend state before
6            <- backend state after "5" (xen-blkback switched to Closed)
6            <- frontend state (Closed)
6            <- frontend state after "4": unchanged, talk_to_blkback() returned -EBUSY
xvdi 202:128  0   0B  0 disk
frontend alive
e2e-gx-blkf console: 0 BUG/WARNING/Oops/panic lines
```

## Afterwards

The first `qvm-block detach` after the test fails after 20 s ("Got empty response from qubesd") and a second one succeeds.
That comes from the test leaving the backend's own state node at 4 while xen-blkback considers itself Closed, so libxl
waits for a state the backend never writes; it is not the frontend. When the backend writes 6 again (as a real backend
would), detach succeeds at once and a fresh attach in the same frontend qube works, reads OK, and kmemleak reports
0 unreferenced objects (`logs/reattach-patched-5-4-6/`, `logs/reattach-kmemleak-patched-5-4-6/`). Backend writing only 5:
detach and re-attach work on stock and patched alike (`logs/reattach-stock-5/`, `logs/reattach-patched-5/`).

## Not covered
Resume/migration (`blkfront_resume()`), which frees the rings before `talk_to_blkback()`, was not exercised: Qubes does not
save/restore these qubes. Multi-page rings were negotiated by default (`max-ring-page-order = 4` offered by the backend).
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
