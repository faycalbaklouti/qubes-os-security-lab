cd /root/e2e/GX-blk
mv logs/blkback1b-stock logs/blkback1b-stock-invalid-no-loop
./gx-blk.sh prep
qvm-run -u root -p --no-gui e2e-gx-blkf "cat /sys/bus/xen/drivers_autoprobe"
bash blkback1b.sh stock
