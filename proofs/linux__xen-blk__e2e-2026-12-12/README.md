# Linux xen-blkfront and xen-blkback fixes: end-to-end test record (12 Dec 2026)

Two xen-blkfront bugs let a Xen backend guest crash the kernel of the guest using its disk. A frontend guest can put a kernel WARNING into the log of the backend guest through one xen-blkback bug, which is a crash with `panic_on_warn`. Three RFC patches fix these bugs.
All three were tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with two throwaway PVH guests, before
and after each patch, plus a normal-use regression run.

The patches went out on 12 Dec 2026 as anonymous `[RFC PATCH]` mails without `Signed-off-by:`
([submission notes](../../docs/uncovered-territories-coverage-2026-12-12.md#same-day-kernel-and-xen-work)).

## Result

| Patch | Unpatched (torvalds/linux `c7e6e95444f8`) | Patched | Record |
|---|---|---|---|
| xen-blkfront 1/2: do not set up the rings of a closed device again | backend writes state 5, then 4: `kernel BUG at drivers/block/xen-blkfront.c:1903!`, kernel panic | no BUG, frontend stays Closed, guest keeps running | [xen-blkfront-1](xen-blkfront-1/README.md) |
| xen-blkfront 2/2: do not connect a device again after an error | bogus `rsp_prod`, then state 4: `kernel BUG at drivers/block/xen-blkfront.c:1083!`, kernel panic | device stays disabled, guest keeps running, detach and a new attach work | [xen-blkfront-2](xen-blkfront-2/README.md) |
| xen-blkback: mark a ring active only after it was set up | frontend says Initialised without `event-channel`, or with an unmappable `ring-ref`: `WARNING: drivers/block/xen-blkback/xenbus.c:338` | same error message, no WARNING, backend device released on detach, kmemleak 0 | [xen-blkback-1](xen-blkback-1/README.md) |

Normal use (mkfs, 32 MiB write/read with sha256, detach/re-attach, online grow/shrink, frontend restart
with a persistent attachment) gave the same results on both kernels, with no BUG or WARNING lines.
The blkfront 1/2 crash and the blkback warning also reproduced on the kernel that Qubes shipped on 12 Dec 2026, `6.18.64-1.qubes.fc41`.

## How the misbehaving peer was simulated

The throwaway peer guest ran `xenstore-write` as root on its own xenstore nodes. For the bogus response, a small
test module ran in the backend guest (`xen-blkfront-2/scripts/blkback_badrsp.c`). Each record has the exact
commands, kernel versions and config, the console output as printed, and the raw logs.

## Kernels

Stock is torvalds/linux `c7e6e95444f8` (master on 12 Dec 2026). The patched build is the same tree plus these
three patches and four unrelated Xen driver fixes in other files (netfront, netback, x86/xen, gntalloc). KASAN was
off because the KASAN builds did not boot as Xen guests. kmemleak and DEBUG_VM were on. KSM was off in dom0, and
nothing here depends on timing or memory.

## Not covered

- The blkfront resume path (`blkfront_resume()`).
- The `indirect_pages` BUG_ON in blkfront 2/2. It needs a trusted backend, and Qubes uses bounce buffers for these.
- A multi-queue frontend that fails on a later ring in blkback.

## XSA-544

[XSA544-CHECK.md](XSA544-CHECK.md): both XSA-544 Linux fixes are already in `c7e6e95444f8`. These patches
touch different code and apply cleanly on top.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
