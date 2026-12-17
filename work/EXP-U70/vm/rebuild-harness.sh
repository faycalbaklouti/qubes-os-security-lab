#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
H=$L/harness
KOUT=${KOUT:-$L/build/out-tip}
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-kbuild bash -c "
set -e
cd $H
gcc -O2 -Wall -Wextra -o pvioreq pvioreq.c -lxendevicemodel -lxenforeignmemory -lxenevtchn
gcc -O2 -Wall -Wextra -pthread -o evtfd_stress evtfd_stress.c
gcc -O2 -Wall -Wextra -o gntshare gntshare.c
gcc -O2 -Wall -Wextra -o memhog memhog.c
gcc -O2 -Wall -Wextra -static -pthread -o dmabuf_test dmabuf_test.c
make -s -C $KOUT M=$H modules
"
cd $L/vm
for f in pvioreq evtfd_stress gntshare pvremap_probe.ko; do
	./vmssh "cat > /root/$f.new && mv /root/$f.new /root/$f && chmod +x /root/$f" < $H/$f
done
./vmssh "rmmod pvremap_probe 2>/dev/null; insmod /root/pvremap_probe.ko && echo PROBE_LOADED"
sha256sum $H/pvioreq $H/pvremap_probe.ko $H/evtfd_stress $H/gntshare $H/dmabuf_test
