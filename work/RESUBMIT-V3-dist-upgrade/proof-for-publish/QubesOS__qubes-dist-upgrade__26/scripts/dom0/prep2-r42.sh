#!/bin/bash
# Second part of the preparation. The stock template has no lvm2, so the qubes cannot build a volume group
# themselves; each gets a prepared 2 MiB image of one (build-vg-images.sh) and writes it at every boot.
set -u
T=/root/t
. $T/lib.sh
echo "## prep2 date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum $T/vg-qube_netvg.img $T/vg-qube_workvg.img
vg_writer() {  # <qube> <image>
    echo "## $1 writes $(basename "$2") onto /dev/xvdc at every boot"
    timeout 60 qvm-run -p -u root "$1" 'rm -f /rw/hdr/build-vg.sh; cat > /rw/hdr/pv.img; sha256sum /rw/hdr/pv.img' < "$2"
    timeout 60 qvm-run -p -u root "$1" 'cat > /rw/config/rc.local; chmod +x /rw/config/rc.local; cat /rw/config/rc.local' < $T/qube-rc.local
}
vg_writer sys-net $T/vg-qube_netvg.img
vg_writer work $T/vg-qube_workvg.img
echo "## all qubes restarted, as after a boot"
qvm-shutdown --wait --all 2>&1 | tail -1
timeout 1200 qvm-start sys-net sys-firewall sys-usb work; echo "start rc=$?"
wait_written sys-net; wait_written work
echo "## network from sys-firewall: HTTP status $(timeout 120 qvm-run -p -u root sys-firewall 'curl -sS -o /dev/null -w "%{http_code}" https://yum.qubes-os.org/r4.3/current/dom0/fc41/repodata/repomd.xml' 2>&1)"
bash $T/observe.sh R4.2-PREPARED
echo "PREP2 DONE $(date -u +%FT%TZ)"
