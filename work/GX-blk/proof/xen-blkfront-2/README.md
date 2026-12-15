# xen-blkfront 2/2: do not connect a device again after an error

After blkfront disables a device because the backend sent an impossible response, one more `Connected` (4) write by the
backend crashes the frontend kernel. Stock: `kernel BUG at drivers/block/xen-blkfront.c:1083!`
(`BUG_ON(info->gd != NULL)` in `xlvbd_alloc_gendisk()`), kernel panic. Patched: no BUG, the device stays disabled,
and it can be detached and a new one attached normally.

Evidence tier: live, bare metal. The misbehaving backend is simulated inside the throwaway backend qube: a test module
(`scripts/blkback_badrsp.c`, built against the stock kernel's build tree) looks up the xen-blkback device, moves the
shared ring's `rsp_prod` 1000 entries ahead and notifies the frontend; then `xenstore-write` sets the backend state to 4.
Because Qubes marks a non-dom0 backend untrusted (bounce buffers on), the stock crash is the `info->gd` BUG_ON; the
`indirect_pages` BUG_ON in `blkfront_setup_indirect()` needs a trusted backend and was not reached here.

## Result

| Kernel in `e2e-gx-blkf` | After bogus response | After `state 4` |
|---|---|---|
| stock | `xvdi: illegal number of responses 1000`, `xvdi disabled for further use` | `kernel BUG at drivers/block/xen-blkfront.c:1083!`, `Kernel panic - not syncing: Fatal exception` |
| patched | same two lines | nothing logged, qube alive, 0 BUG/WARNING/Oops lines |

## Commands (dom0, `scripts/gx-blk.sh blkfront2 <label>`)

```
qvm-block attach e2e-gx-blkf e2e-gx-blkb:loop0
qvm-run -u root -p e2e-gx-blkf 'dd if=/dev/xvdi of=/dev/null bs=1M count=4 iflag=direct'
FID=$(xl domid e2e-gx-blkf)
qvm-run -u root -p e2e-gx-blkb "insmod /home/user/blkback_badrsp.ko dev=vbd-$FID-51840; rmmod blkback_badrsp"
qvm-run -u root -p e2e-gx-blkb "xenstore-write backend/vbd/$FID/51840/state 4"
```

## Stock (`logs/blkfront2-stock/console-e2e-gx-blkf.log`)

```
[    7.541736] xvdi: illegal number of responses 1000
[    7.541754] xvdi disabled for further use
[    9.925724] kernel BUG at drivers/block/xen-blkfront.c:1083!
[    9.925739] Oops: invalid opcode: 0000 [#1] SMP NOPTI
[    9.925751] CPU: 0 UID: 0 PID: 66 Comm: xenwatch Not tainted 7.4.0-rc6-gxnkstock #1 PREEMPT(full)
[    9.925766] RIP: 0010:xlvbd_alloc_gendisk+0x487/0x710 [xen_blkfront]
[    9.925920] Call Trace:
[    9.925944]  blkfront_connect+0x1a2/0x3a0 [xen_blkfront]
[    9.925954]  xenwatch_thread+0x92/0x1c0
[    9.926889] Kernel panic - not syncing: Fatal exception
```

## Patched (`logs/blkfront2-patched/`)

```
[  308.715247] blkback_badrsp: vbd-1684-51840: rsp_prod 1 -> 1001, frontend notified     (backend qube)
[    7.595301] xvdi: illegal number of responses 1000                                   (frontend qube)
[    7.595322] xvdi disabled for further use
4
frontend alive
e2e-gx-blkf console: 0 BUG/WARNING/Oops/panic lines
```
Afterwards `qvm-block detach` succeeded, a new attach gave a working `xvdi` (4 MiB direct read OK) in the same qube
(`logs/reattach-after-blkfront2-patched/`).

## Not covered
The `indirect_pages` BUG_ON path (trusted backend, no bounce buffers), and the legitimate capacity-change path is covered
only by the regression run (`Setting capacity to 196608` on the patched kernel).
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
