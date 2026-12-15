#!/bin/bash
. /root/e2e/w2c/lib.sh
mkdir -p $D/logs
exec > >(tee -a $D/logs/00-setup.log) 2>&1
hdr
r rpm -q xen-hypervisor
printf 'backup-test-passphrase\n' > $PASS; chmod 600 $PASS
r mkdir -p /var/tmp/e2e-w2c-pool
r qvm-pool add e2e-w2c-pool file -o dir_path=/var/tmp/e2e-w2c-pool
mk() { r qvm-create -C AppVM -t $TPL -l red --prop netvm= --prop memory=$1 --prop maxmem=$1 --prop vcpus=1 "${@:3}" $2; }
mk 600 $DEST
mk 400 $SRC -P e2e-w2c-pool
mk 400 $OK
mk 400 $BIG
mk 400 $B
mk 400 $F
r qvm-volume resize $BIG:private 4GiB
r qvm-volume resize $DEST:private 4GiB
r qvm-start $OK
inq $OK 'su user -c "echo backup-marker > /home/user/marker.txt; dd if=/dev/urandom of=/home/user/rand.bin bs=1M count=25 status=none; sync; ls -l /home/user"'
r qvm-shutdown --wait $OK
r qvm-start $BIG
inq $BIG 'su user -c "dd if=/dev/urandom of=/home/user/rand.bin bs=1M count=2200 status=none; sync; ls -l /home/user; df -h /home/user | tail -1"'
r qvm-shutdown --wait $BIG
r qvm-start $DEST
inq $DEST 'su user -c "mkdir -p /home/user/bk /home/user/bk-good"; df -h /home/user | tail -1'
r qvm-start $SRC
r qvm-start $B
state $DEST $SRC $OK $BIG $B $F
echo SETUP-DONE
