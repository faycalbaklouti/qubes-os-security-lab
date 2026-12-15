cd /root/e2e/GX-blk
mv logs/regression-patched logs/regression-patched-invalid-stale-mount
qvm-block list e2e-gx-blkb
qvm-shutdown --wait --timeout 60 e2e-gx-blkf || qvm-kill e2e-gx-blkf
qvm-start e2e-gx-blkf
qvm-run -u root -p --no-gui e2e-gx-blkf "uname -r; findmnt /mnt/t; ls /dev/xvdi"
./gx-blk.sh regression patched 2>&1 | head -42
