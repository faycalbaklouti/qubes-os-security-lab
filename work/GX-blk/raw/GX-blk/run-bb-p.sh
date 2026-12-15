cd /root/e2e/GX-blk
./gx-blk.sh boot e2e-gx-blkb 7.4.0-rc6-gxnkpatched > /dev/null 2>&1
./gx-blk.sh boot e2e-gx-blkf 7.4.0-rc6-gxnkstock > /dev/null 2>&1
./gx-blk.sh blkback1 patched 2>&1 | tail -30
