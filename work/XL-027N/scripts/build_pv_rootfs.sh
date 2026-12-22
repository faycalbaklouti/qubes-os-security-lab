#!/usr/bin/env bash
set -euo pipefail

IMG="/root/pvguest.img"
MNT="/mnt/pvguest"

rm -f "$IMG"
mkdir -p "$MNT"
truncate -s 2G "$IMG"
mkfs.ext4 -q -F "$IMG"
mount -o loop "$IMG" "$MNT"
cleanup() {
    umount "$MNT" 2>/dev/null || true
}
trap cleanup EXIT

mkdir -p "$MNT"/{proc,sys,dev,run,tmp,root,var/log/xen,var/run/xen,var/lib/xen,etc/xen/scripts}

for d in bin sbin lib lib64; do
    if [ -L "/$d" ]; then
        cp -a "/$d" "$MNT/$d"
    elif [ -d "/$d" ]; then
        cp -a "/$d" "$MNT/$d"
    fi
done

mkdir -p "$MNT/usr"
for d in bin sbin lib lib64 libexec; do
    [ -e "/usr/$d" ] && cp -a "/usr/$d" "$MNT/usr/$d"
done
mkdir -p "$MNT/usr/share"
cp -a /usr/share/misc "$MNT/usr/share/" 2>/dev/null || true
cp -a /etc "$MNT/"

cat >"$MNT/xl027n-init" <<'INITEOF'
#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
mkdir -p /dev/pts /dev/shm /proc/xen
mount -t devpts devpts /dev/pts 2>/dev/null || true
mount -t xenfs xenfs /proc/xen 2>/dev/null || true
mount -t tmpfs tmpfs /run
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /var/log
mount -t tmpfs tmpfs /var/run
mount -t tmpfs tmpfs /var/lib/xen
mkdir -p /var/log/xen /var/run/xen /var/lib/xen /run/xen /run/xen-hotplug

for m in xen_evtchn xen_gntdev xen_gntalloc xen_privcmd xen_netback xen_blkback xen_netfront xen_blkfront; do
    modprobe "$m" 2>/dev/null || true
done

MYDOM=$(xenstore-read domid 2>/dev/null || echo unknown)
echo "XL027N-PV-READY domid=$MYDOM kernel=$(uname -r)"

while true; do
    SEQ=$(xenstore-read "/local/domain/$MYDOM/data/seq" 2>/dev/null || true)
    if [ -n "$SEQ" ] && [ "$SEQ" != "${LAST_SEQ:-}" ]; then
        LAST_SEQ="$SEQ"
        CMD=$(xenstore-read "/local/domain/$MYDOM/data/cmd" 2>/dev/null || true)
        echo "XL027N-PV-EXEC seq=$SEQ cmd=$CMD"
        if [ "$CMD" = "POWEROFF" ]; then
            echo "XL027N-PV-BYE seq=$SEQ"
            poweroff -f
        fi
        bash -c "$CMD" 2>&1
        RC=$?
        echo "XL027N-PV-DONE seq=$SEQ rc=$RC"
        xenstore-write "/local/domain/$MYDOM/data/done" "$SEQ:$RC" 2>/dev/null || true
    fi
    sleep 0.1
done
INITEOF
chmod 0755 "$MNT/xl027n-init"

sync
umount "$MNT"
trap - EXIT
ls -lh "$IMG"
echo "PVGUEST IMAGE BUILT OK"
