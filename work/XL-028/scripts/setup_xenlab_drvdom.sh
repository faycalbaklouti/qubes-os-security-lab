#!/bin/bash
set -euo pipefail

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq valgrind nftables
valgrind --version
nft --version
file /usr/lib/libxenlight.so.*

KVER=$(uname -r)
mkdir -p /run/xen-hotplug
rm -f /root/drvdom.img /root/client.img
truncate -s 2G /root/drvdom.img
mkfs.ext4 -q -F /root/drvdom.img
mkdir -p /mnt/drvdom
mount -o loop /root/drvdom.img /mnt/drvdom

mkdir -p /mnt/drvdom/{bin,sbin,lib,lib64,usr,etc,dev,proc,sys,run,tmp,var/log/xen,var/run/xenstored,var/lib/xen,root,mnt}
chmod 1777 /mnt/drvdom/tmp

for d in /bin /sbin /lib /lib64; do
  if [ -L "$d" ]; then
    rm -rf "/mnt/drvdom$d"
    cp -a "$d" "/mnt/drvdom$d"
  elif [ -d "$d" ]; then
    cp -a "$d/." "/mnt/drvdom$d/"
  fi
done

cp -a /etc/. /mnt/drvdom/etc/
mkdir -p /mnt/drvdom/usr/{bin,sbin,lib,libexec,share}
cp -a /usr/bin/. /mnt/drvdom/usr/bin/
cp -a /usr/sbin/. /mnt/drvdom/usr/sbin/
cp -a /usr/lib64 /mnt/drvdom/usr/lib64
cp -a /usr/libexec/. /mnt/drvdom/usr/libexec/ 2>/dev/null || true

for entry in /usr/lib/*; do
  base=$(basename "$entry")
  case "$base" in
    debug|modules|firmware|gcc|llvm*|python3*) continue ;;
  esac
  cp -a "$entry" "/mnt/drvdom/usr/lib/$base"
done

dpkg -L libc6-dbg | while read -r p; do
  if [ -f "$p" ] || [ -L "$p" ]; then
    mkdir -p "/mnt/drvdom$(dirname "$p")"
    cp -a "$p" "/mnt/drvdom$p"
  fi
done

mkdir -p "/mnt/drvdom/usr/lib/modules/$KVER"
cp -a "/usr/lib/modules/$KVER/." "/mnt/drvdom/usr/lib/modules/$KVER/"

cat > /mnt/drvdom/etc/xen/scripts/vif-xl028 <<'EOF'
#!/bin/bash
set -e
dir=$(dirname "$0")
. "$dir/vif-common.sh"

LOG=/var/log/xen/vif-xl028.log
printf "%s command=%s vif=%s path=%s ip=%s\n" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$command" "$vif" "$XENBUS_PATH" "${ip:-}" >> "$LOG"

case "$command" in
  online)
    ip link set dev "$vif" up
    ip addr replace 10.137.0.1/32 dev "$vif"
    if [ -n "${ip:-}" ]; then
      for addr in ${ip}; do
        ip route replace "${addr}/32" dev "$vif"
        nft add element ip qubes allowed "{ \"$vif\" . $addr }"
        nft add element ip qubes downstream "{ $addr }"
      done
    fi
    success
    ;;
  offline)
    if [ -n "${ip:-}" ]; then
      for addr in ${ip}; do
        nft delete element ip qubes allowed "{ \"$vif\" . $addr }" 2>/dev/null || true
        nft delete element ip qubes downstream "{ $addr }" 2>/dev/null || true
        ip route del "${addr}/32" dev "$vif" 2>/dev/null || true
      done
    fi
    ip link set dev "$vif" down 2>/dev/null || true
    ;;
esac
EOF
chmod +x /mnt/drvdom/etc/xen/scripts/vif-xl028
cp -a /mnt/drvdom/etc/xen/scripts/vif-xl028 /etc/xen/scripts/vif-xl028

cat > /mnt/drvdom/sbin/guest-init <<'EOF'
#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
mkdir -p /dev/pts /run /tmp /var/log/xen /var/run/xenstored /proc/xen
mount -t devpts devpts /dev/pts 2>/dev/null || true
mount -t tmpfs tmpfs /run
mkdir -p /run/xen-hotplug
mount -t tmpfs tmpfs /tmp
mount -t xenfs xenfs /proc/xen 2>/dev/null || true

for m in xen-evtchn xen-gntdev xen-privcmd xen-netback xen-blkback xen-netfront xen-blkfront loop; do
  modprobe "$m" 2>/dev/null || true
done

ip link set lo up 2>/dev/null || true

if command -v nft >/dev/null 2>&1; then
  nft -f - <<'NFT'
table ip qubes {
  set downstream {
    type ipv4_addr
  }
  set allowed {
    type ifname . ipv4_addr
  }
}
NFT
fi

DOMID=$(xenstore-read domid)
echo "GUEST_READY domid=$DOMID"
xenstore-write "/local/domain/$DOMID/data/ready" "1"

LAST_SEQ=""
while true; do
  REQ=$(xenstore-read "/local/domain/$DOMID/data/req" 2>/dev/null || true)
  if [ -n "$REQ" ]; then
    SEQ=${REQ%%:*}
    CMD=${REQ#*:}
    if [ "$SEQ" != "$LAST_SEQ" ]; then
      LAST_SEQ="$SEQ"
      echo "===CMD_BEGIN $SEQ==="
      set +e
      bash -c "$CMD" 2>&1
      RC=$?
      set -e
      echo "===CMD_END $SEQ rc=$RC==="
      xenstore-write "/local/domain/$DOMID/data/done" "${SEQ}:${RC}"
    fi
  fi
  sleep 0.1
done
EOF
chmod +x /mnt/drvdom/sbin/guest-init

umount /mnt/drvdom
cp --sparse=always /root/drvdom.img /root/client.img
