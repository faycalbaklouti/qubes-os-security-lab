# Linux xen-blkfront and xen-blkback fixes: end-to-end test record (12 Dec 2026)

A block backend in one Xen guest can crash the kernel of the guest that uses its disk (two xen-blkfront
bugs), and a frontend guest can put a kernel WARNING into the backend guest's log (one xen-blkback bug,
a crash with `panic_on_warn`). This folder holds the test record for the three RFC patches that fix them.
All three were tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with two throwaway PVH guests, before
and after each patch, plus a normal-use regression run.

| Patch | Unpatched (torvalds/linux `c7e6e95444f8`) | Patched | Record |
|---|---|---|---|
| xen-blkfront 1/2: do not set up the rings of a closed device again | backend writes state 5, then 4: `kernel BUG at drivers/block/xen-blkfront.c:1903!`, kernel panic | no BUG, frontend stays Closed, guest keeps running | [xen-blkfront-1/README.md](xen-blkfront-1/README.md) |
| xen-blkfront 2/2: do not connect a device again after an error | bogus `rsp_prod`, then state 4: `kernel BUG at drivers/block/xen-blkfront.c:1083!`, kernel panic | device stays disabled, guest keeps running, detach and a new attach work | [xen-blkfront-2/README.md](xen-blkfront-2/README.md) |
| xen-blkback: mark a ring active only after it was set up | frontend says Initialised without `event-channel`, or with an unmappable `ring-ref`: `WARNING: drivers/block/xen-blkback/xenbus.c:338` | same error message, no WARNING, backend device released on detach, kmemleak 0 | [xen-blkback-1/README.md](xen-blkback-1/README.md) |

Normal use (mkfs, 32 MiB write/read with sha256, detach/re-attach, online grow/shrink, frontend restart
with a persistent attachment) gave the same results on both kernels, with no BUG or WARNING lines.
The blkfront 1/2 crash and the blkback warning also reproduce on the kernel Qubes ships today
(`6.18.64-1.qubes.fc41`).

How the misbehaving peer was simulated: `xenstore-write` as root inside the throwaway peer guest on its own
xenstore nodes, plus a small test module in the backend guest for the bogus response
(`xen-blkfront-2/scripts/blkback_badrsp.c`). Each record has the exact commands, kernel versions and config,
verbatim console output and the raw logs.

Kernels: stock is torvalds/linux `c7e6e95444f8` (master on 12 Dec 2026). The patched build is the same tree
plus these three patches and four unrelated Xen driver fixes in other files (netfront, netback, x86/xen,
gntalloc). KASAN was off because the KASAN builds did not boot as Xen guests; kmemleak and DEBUG_VM were on.
KSM was off in dom0.

Not covered: the blkfront resume path (`blkfront_resume()`), the `indirect_pages` BUG_ON in blkfront 2/2
(it needs a trusted backend; Qubes uses bounce buffers for these), and a multi-queue frontend that fails on
a later ring in blkback.

[XSA544-CHECK.md](XSA544-CHECK.md): both XSA-544 Linux fixes are already in `c7e6e95444f8`; these patches
touch different code and apply cleanly on top.
