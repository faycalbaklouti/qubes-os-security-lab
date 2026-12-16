# Upstream QEMU history cited by qemu-fuzz

From `git log` / `git show` in the QEMU clone (master 20c0565dea), 13 Dec 2026.

## system/dma-helpers.c: the discard of an unaligned tail

58f423fbd5f7f435e8dc56dfa565b043d20d1e1b, 2014-07-09, Kevin Wolf, "dma-helpers: Fix too long qiov":

```
If the size of the scatter/gather list isn't a multiple of 512, the
number of sectors for the block layer request is rounded down, resulting
in a qiov that doesn't match the request length. Truncate the qiov to the
new length of the request.

+    if (dbs->iov.size & ~BDRV_SECTOR_MASK) {
+        qemu_iovec_discard_back(&dbs->iov, dbs->iov.size & ~BDRV_SECTOR_MASK);
+    }
```

99868af3d0a75cf6a515a9aa81bf0d7bcb39eadb, 2016-10-27, Mark Cave-Ayland, "dma-helpers: explicitly pass
alignment into DMA helpers":

```
-    if (dbs->iov.size & ~BDRV_SECTOR_MASK) {
-        qemu_iovec_discard_back(&dbs->iov, dbs->iov.size & ~BDRV_SECTOR_MASK);
+    if (!QEMU_IS_ALIGNED(dbs->iov.size, dbs->align)) {
+        qemu_iovec_discard_back(&dbs->iov,
+                                QEMU_ALIGN_DOWN(dbs->iov.size, dbs->align));
     }
```

`BDRV_SECTOR_MASK` is `~(BDRV_SECTOR_SIZE - 1)`, so the old length `size & ~BDRV_SECTOR_MASK` is
`size % 512`, the unaligned remainder; the new length `QEMU_ALIGN_DOWN(size, align)` is the aligned
bulk. `qemu_iovec_discard_back(qiov, bytes)` removes `bytes` from the end (`util/iov.c`).
These are the only two commits that touched this block (`git log -S qemu_iovec_discard_back`).

## system/dma-helpers.c: cancelling while waiting for a map client

539343c0a47e19d5dd64d846d64d084d9793681f, 2019-07-29, Paolo Bonzini, "dma-helpers: ensure AIO callback
is invoked after cancellation":

```
dma_aio_cancel unschedules the BH if there is one, which corresponds
to the reschedule_dma case of dma_blk_cb.  This can stall the DMA
permanently, because dma_complete will never get invoked and therefore
nobody will ever invoke the original AIO callback in dbs->common.cb.

Fix this by invoking the callback (which is ensured to happen after
a bdrv_aio_cancel_async, or done manually in the dbs->bh case), [...]

+    if (dbs->common.cb) {
+        dbs->common.cb(dbs->common.opaque, -ECANCELED);
+    }
```

The callback is called, but the request's reference is never dropped. `bdrv_aio_cancel()` on master:

```
void bdrv_aio_cancel(BlockAIOCB *acb)
{
    GLOBAL_STATE_CODE();
    qemu_aio_ref(acb);
    bdrv_aio_cancel_async(acb);
    AIO_WAIT_WHILE_UNLOCKED(NULL, acb->refcnt > 1);
    qemu_aio_unref(acb);
}
```

## hw/usb: the same assertion fixed for OHCI and UHCI, not for EHCI

- 3c3c233677d4f2fe5f35c5d6d6e9b53df48054f4 "hw/usb/hcd-ohci: Fix #1510, #303: pid not IN or OUT"
- d0af3cd0274e265435170a583c72b9f0a4100dff "hw/usb/hcd-uhci: don't assert for SETUP to non-0 endpoint"
  (Peter Maydell, 2025-09-15; "This bug has been tracked as CVE-2024-8354", "Fixes:
  https://gitlab.com/qemu-project/qemu/-/issues/2548"; stable cherry-pick dfae27159d)
- e59928b3d1 (2012-05-10) "ehci: cache USBDevice in EHCIQueue" introduced the
  `usb_ep_get(p->queue->dev, p->pid, endp)` call in `ehci_execute()`, which is unchanged on master.
