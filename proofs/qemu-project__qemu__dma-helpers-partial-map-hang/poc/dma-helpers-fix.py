#!/usr/bin/env python3
"""qemu-fuzz finding-02: apply one of the two dma-helpers fixes to system/dma-helpers.c.
usage: dma-helpers-fix.py <1|2> <path/to/system/dma-helpers.c>"""
import sys

mode, path = sys.argv[1], sys.argv[2]
s = open(path).read()

if mode == "1":
    anchor = "    qemu_iovec_reset(&dbs->iov);\n}\n"
    helper = anchor + """
/*
 * Give back the last @len bytes that dma_blk_cb() mapped into dbs->iov:
 * unmap the mappings that are dropped completely, shorten the one that is
 * kept in part (dma_blk_unmap() releases it later), and move the
 * scatter/gather cursor back so that the next pass maps these bytes again.
 */
static void dma_blk_unmap_tail(DMAAIOCB *dbs, size_t len)
{
    size_t rewind = len;

    while (len) {
        struct iovec *iov = &dbs->iov.iov[dbs->iov.niov - 1];

        if (iov->iov_len > len) {
            iov->iov_len -= len;
            dbs->iov.size -= len;
            break;
        }
        dma_memory_unmap(dbs->sg->as, iov->iov_base, iov->iov_len,
                         dbs->dir, 0);
        len -= iov->iov_len;
        dbs->iov.size -= iov->iov_len;
        dbs->iov.niov--;
    }

    while (rewind) {
        dma_addr_t n;

        if (dbs->sg_cur_byte == 0) {
            dbs->sg_cur_index--;
            dbs->sg_cur_byte = dbs->sg->sg[dbs->sg_cur_index].len;
        }
        n = MIN(rewind, dbs->sg_cur_byte);
        dbs->sg_cur_byte -= n;
        rewind -= n;
    }
}
"""
    old = """    if (!QEMU_IS_ALIGNED(dbs->iov.size, dbs->align)) {
        qemu_iovec_discard_back(&dbs->iov,
                                QEMU_ALIGN_DOWN(dbs->iov.size, dbs->align));
    }
"""
    new = """    /*
     * Send whole blocks only, unless less than one block could be mapped.
     * The rest is mapped again on the next pass.
     */
    if (dbs->iov.size > dbs->align &&
        !QEMU_IS_ALIGNED(dbs->iov.size, dbs->align)) {
        dma_blk_unmap_tail(dbs, dbs->iov.size % dbs->align);
    }
"""
    assert s.count(anchor) == 1, "dma_blk_unmap() end not found exactly once"
    assert s.count(old) == 1, "discard block not found exactly once"
    s = s.replace(anchor, helper).replace(old, new)
elif mode == "2":
    old = """    if (dbs->common.cb) {
        dbs->common.cb(dbs->common.opaque, -ECANCELED);
    }
}
"""
    new = """    dma_complete(dbs, -ECANCELED);
}
"""
    assert s.count(old) == 1, "cancel callback block not found exactly once"
    s = s.replace(old, new)
else:
    sys.exit("mode must be 1 or 2")
open(path, "w").write(s)
print(f"applied dma-helpers fix {mode} to {path}")
