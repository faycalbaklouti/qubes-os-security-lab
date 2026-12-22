#!/bin/bash
set -euo pipefail

gcc -O2 -Wall -Wextra -o /root/guest_worker /root/guest_worker.c -lxenstore -lxenevtchn -lpthread

KVER=$(uname -r)
mkdir -p /run/xen-hotplug
rm -f /root/pvh-guest.img /root/pvh-drvdom.img
truncate -s 1G /root/pvh-guest.img
mkfs.ext4 -q -F /root/pvh-guest.img
mkdir -p /mnt/pvhguest
mount -o loop /root/pvh-guest.img /mnt/pvhguest

mkdir -p /mnt/pvhguest/{bin,sbin,lib,lib64,usr,etc,dev,proc,sys,run,tmp,var/log/xen,var/run/xenstored,root}
chmod 1777 /mnt/pvhguest/tmp

for d in /bin /sbin /lib /lib64; do
  if [ -L "$d" ]; then
    rm -rf "/mnt/pvhguest$d"
    cp -a "$d" "/mnt/pvhguest$d"
  elif [ -d "$d" ]; then
    cp -a "$d/." "/mnt/pvhguest$d/"
  fi
done

cp -a /etc/. /mnt/pvhguest/etc/
mkdir -p /mnt/pvhguest/usr/{bin,sbin,lib,libexec}
cp -a /usr/bin/. /mnt/pvhguest/usr/bin/
cp -a /usr/sbin/. /mnt/pvhguest/usr/sbin/
cp -a /usr/lib64 /mnt/pvhguest/usr/lib64 2>/dev/null || true

for entry in /usr/lib/*; do
  base=$(basename "$entry")
  case "$base" in
    debug|modules|firmware|gcc|llvm*|python3*) continue ;;
  esac
  cp -a "$entry" "/mnt/pvhguest/usr/lib/$base"
done

mkdir -p "/mnt/pvhguest/usr/lib/modules/$KVER"
cp -a "/usr/lib/modules/$KVER/." "/mnt/pvhguest/usr/lib/modules/$KVER/"
cp -a /root/guest_worker /mnt/pvhguest/usr/local/bin/guest_worker 2>/dev/null || {
  mkdir -p /mnt/pvhguest/usr/local/bin
  cp -a /root/guest_worker /mnt/pvhguest/usr/local/bin/guest_worker
}

cat > /mnt/pvhguest/sbin/xl029b-init <<'EOF'
#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
mkdir -p /dev/pts /run /tmp /proc/xen
mount -t devpts devpts /dev/pts 2>/dev/null || true
mount -t tmpfs tmpfs /run
mount -t tmpfs tmpfs /tmp
mount -t xenfs xenfs /proc/xen 2>/dev/null || true

for m in xen-evtchn xen-gntdev xen-netback xen-netfront xen-blkfront; do
  modprobe "$m" 2>/dev/null || true
done

DOMID=$(xenstore-read domid)
echo "PVH_INIT_READY domid=$DOMID"
xenstore-write "/local/domain/$DOMID/data/init_ready" "1"

LAST_SEQ=""
while true; do
  REQ=$(xenstore-read "/local/domain/$DOMID/data/req" 2>/dev/null || true)
  if [ -n "$REQ" ]; then
    SEQ=${REQ%%:*}
    CMD=${REQ#*:}
    if [ "$SEQ" != "$LAST_SEQ" ]; then
      LAST_SEQ="$SEQ"
      echo "===PVH_CMD_BEGIN $SEQ==="
      set +e
      bash -c "$CMD" 2>&1
      RC=$?
      set -e
      echo "===PVH_CMD_END $SEQ rc=$RC==="
      xenstore-write "/local/domain/$DOMID/data/done" "${SEQ}:${RC}"
    fi
  fi
  sleep 0.1
done
EOF
chmod +x /mnt/pvhguest/sbin/xl029b-init

umount /mnt/pvhguest
cp --sparse=always /root/pvh-guest.img /root/pvh-drvdom.img
echo "PVH_IMAGES_READY"
