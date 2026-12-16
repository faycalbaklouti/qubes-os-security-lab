# qemu-fuzz Finding: Permanent Bounce-Buffer Leak + BQL Deadlock in `system/dma-helpers.c`

Triaged by: `google/gemini-4-neon` on `2026-12-13` (live `gdb` inspection on `build-host-1` boot_id `03c1f25f-f96a-42fc-a8fb-568056a3ad7b`).

## Affected Builds & Upstream Status
- `release4.3` (QEMU 9.0.2 + Qubes R4.3 patches): **AFFECTED** — caught live in `release4.3/ide-hd` worker PID `1553663` (job 47, hung >50 min).
- `r43fix` (QEMU 9.0.2 + Qubes R4.3 + all verified tracker patches including `p3-qemu-902/0011`, `0018`, `0019`): **AFFECTED** — caught live in `r43fix/ide-cd` worker PID `1550810` (job 27, hung >55 min).
- `main` (QEMU 11.1.3 + Qubes `main` patches): **AFFECTED** — caught live in `main/ide-cd` worker PID `1557252` (job 49, hung >45 min).
- Upstream QEMU master HEAD (`20c0565dea`, `v11.2.0-rc4`): **UNFIXED** — both buggy hunks remain verbatim in `system/dma-helpers.c:176-179` and `system/dma-helpers.c:199-207`.

## Root Cause (Two Interlocking Bugs in `system/dma-helpers.c`)

### Bug 1: `dma_blk_cb()` (`system/dma-helpers.c:176-179`, regressions `58f423fbd5f` + `99868af3d0a`)
```c
    if (!QEMU_IS_ALIGNED(dbs->iov.size, dbs->align)) {
        qemu_iovec_discard_back(&dbs->iov,
                                QEMU_ALIGN_DOWN(dbs->iov.size, dbs->align));
    }
```
1. `99868af3d0a` ("dma-helpers: explicitly pass alignment into DMA helpers", 2016) replaced `dbs->iov.size & ~BDRV_SECTOR_MASK` with `QEMU_ALIGN_DOWN(dbs->iov.size, dbs->align)`. Because `qemu_iovec_discard_back(qiov, bytes)` (`util/iov.c:707`, sole caller in QEMU) **subtracts** `bytes` from the tail (`qiov->size -= bytes`), it discards the aligned bulk (e.g. `4096` bytes) and keeps only the unaligned remainder (`dbs->iov.size % dbs->align`, e.g. `174` or `346` bytes).
2. `qemu_iovec_discard_back()` drops mapped `iov` entries without calling `dma_memory_unmap()` and without rewinding `dbs->sg_cur_index` / `dbs->sg_cur_byte`. When a guest supplies a PRDT with an unaligned RAM entry (e.g. `174` B) followed by a non-RAM/MMIO entry (`>= 4096` B, mapped via bounce buffer), `dbs->iov.size = 4270` triggers `qemu_iovec_discard_back(&dbs->iov, 4096)`, silently dropping the `4096`-byte bounce-buffer `iov` entry without unmapping it.
3. Result: the `4096`-byte bounce buffer is **permanently leaked**:
   - On QEMU 9.0.2 (`release4.3` and `r43fix`), global `bounce.in_use` stays `true` forever (`bounce = {mr=0x5190000521b0, addr=1510365786, len=4096, in_use=true}`), permanently wedging bounce-buffer DMA for the entire QEMU process.
   - On QEMU 11.1.3 (`main`) and master HEAD, `pci_dev->bus_master_as.bounce_buffer_size` stays `4096 == max_bounce_buffer_size` forever, permanently wedging bounce-buffer DMA for that PCI device's `AddressSpace`.
   - On the next `dma_blk_cb()` pass (`sg_cur_index=1, sg_cur_byte=4096`), `dma_memory_map()` returns `NULL` -> `dbs->iov.size == 0` -> registers `dbs->bh` (`reschedule_dma`) via `cpu_register_map_client` / `address_space_register_map_client` and stalls forever.

### Bug 2: `dma_aio_cancel()` (`system/dma-helpers.c:199-207`, regression `539343c0a47`)
```c
    if (dbs->bh) {
        address_space_unregister_map_client(dbs->sg->as, dbs->bh);
        qemu_bh_delete(dbs->bh);
        dbs->bh = NULL;
    }
    if (dbs->common.cb) {
        dbs->common.cb(dbs->common.opaque, -ECANCELED);
    }
```
When cancelling a `DMAAIOCB` waiting on `dbs->bh` (`dbs->acb == NULL`), `dma_aio_cancel()` unregisters/deletes `dbs->bh` and invokes `dbs->common.cb(..., -ECANCELED)`, **but omits `qemu_iovec_destroy(&dbs->iov)` and `qemu_aio_unref(dbs)`** (unlike `dma_complete()`). When called via `bdrv_aio_cancel()` (e.g. `ide_bus_reset()` at `hw/ide/core.c:2555` on system/PCI reset, or `ahci.c:657`), `bdrv_aio_cancel()` holds an extra ref (`refcnt = 2`) and waits in `AIO_WAIT_WHILE_UNLOCKED(NULL, acb->refcnt > 1)` (`block/io.c:3017`) forever in `ppoll(..., timeout=-1)` while holding the BQL (blocking `call_rcu` on `bql_lock` too). Because QEMU's signalfd blocks `SIGALRM` in thread 1 (`SigBlk: 0000000010002240`, `ShdPnd: 0000000000002000`), libFuzzer's `-timeout=25` never interrupts the deadlocked workers either.

## Live `gdb` Evidence (2026-12-13 ~04:17Z)
- `r43fix/ide-cd` PID `1550810`: `#4 aio_poll -> #5 bdrv_aio_cancel (acb=0x50e000046820, refcnt=2) -> #6 ide_bus_reset -> #7 piix_ide_reset -> #20 qemu_system_reset`. `DMAAIOCB`: `acb=NULL, bh=NULL, offset=174, align=512, sg_cur_index=1, sg_cur_byte=4096, iov.niov=0`. `bus->dma->aiocb=NULL`, `ifs[0].status=0x41 (READY|ERR)`, `ifs[0].sg={0}`. Global `bounce.in_use=true, len=4096`.
- `release4.3/ide-hd` PID `1553663`: identical stack (`bdrv_aio_cancel`, `acb=0x50e000040e00, refcnt=2`), `DMAAIOCB`: `acb=NULL, bh=NULL, offset=346, align=512, sg_cur_index=1, sg_cur_byte=4096, iov.niov=0`. `ifs[0].status=0x41`.
- `main/ide-cd` PID `1557252`: identical stack (`bdrv_aio_cancel` at `block/io.c:3017` -> `ide_bus_reset` at `hw/ide/core.c:2555`), `d->parent_obj.bus_master_as.bounce_buffer_size = 4096 == max_bounce_buffer_size = 4096`, `ifs[0].status=0x41`, `bus->dma->aiocb=NULL`.

## Impact & Scope Assessment
- **Reachable devices:** Every QEMU block device calling `dma_blk_read`/`dma_blk_write`/`dma_blk_io` with `align > 1`: `piix3-ide` (`hw/ide/core.c`, default on every Qubes OS HVM), `ahci` (`hw/ide/ahci.c`), `scsi-disk` (`hw/scsi/scsi-disk.c`), and `nvme` (`hw/nvme/ctrl.c`).
- **Qubes OS threat model:** Non-security (guest self-DoS inside its own per-VM Linux stubdomain; `xl destroy` kills the stubdomain via Xen hypercall regardless of QEMU BQL deadlock). Worth fixing upstream (QEMU `qemu-devel`) and tracking for stubdomain hardening.
- **Note on `ide_cancel_dma_sync()`:** If guest clears `BM_CMD_START` or triggers `SRST` while `dbs->bh != NULL` (instead of PCI/system reset), `blk_drain(s->blk)` sees 0 in-flight block requests and hits `assert(s->bus->dma->aiocb == NULL)` (`hw/ide/core.c:756`).
