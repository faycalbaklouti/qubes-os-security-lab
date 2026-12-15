# EXP-U2-ver end-to-end helpers (sourced)
D=/root/e2e/exp-u2-ver; B=e2e-u2v-usb; F=e2e-u2v-fe; G=e2e-u2v-b2
hdr() {
  echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) xen=$(xl info xen_version) dom0_kernel=$(uname -r) dom0_KSM_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
  rpm -q qubes-core-dom0 qubes-usb-proxy-dom0 python3-qubesadmin qubes-core-admin-client
}
r() { echo "\$ $*"; "$@"; local rc=$?; echo "[exit $rc]"; return $rc; }
inq() { echo "[$1]# $2"; qvm-run -p -u root "$1" "$2"; local rc=$?; echo "[exit $rc]"; return $rc; }
quiet() { "$@" >/dev/null 2>&1; }
mkqubes() {
  for q in $B $F $G; do
    qvm-check -q $q 2>/dev/null || qvm-create -C AppVM -t fedora-44-xfce -l red --prop memory=400 --prop maxmem=400 --prop netvm= --prop vcpus=1 $q
  done
  qvm-start --skip-if-running $B $G
}
usbwr() { # backend, interfaces value
  qvm-run -p -u root $1 "qubesdb-write /qubes-usb-devices/1-1/desc '1234:5678 Manuf Name Serial1' /qubes-usb-devices/1-1/interfaces '$2' /qubes-usb-devices/1-1/usb-ver 2; qubesdb-write /qubes-usb-devices ''"
  echo "[$1]# qubesdb-write /qubes-usb-devices/1-1/interfaces '$2'   (desc '1234:5678 Manuf Name Serial1')"
  sleep 2
}
usbclear() { qvm-run -p -u root $1 "qubesdb-rm /qubes-usb-devices/1-1/; qubesdb-write /qubes-usb-devices ''"; sleep 1; }

f01() { # USB interfaces from QubesDB
  local J0=$(date +%s)
  echo "##### EXP-U2-01: malformed /qubes-usb-devices/<port>/interfaces from a USB backend qube"
  quiet qvm-shutdown --wait $F
  echo "### 1. well-formed interfaces value: device listed, qube with an auto-attach assignment starts (normal use)"
  usbwr $B ':030101:'
  r qvm-usb list $B
  r qvm-usb assign $F $B:1-1
  r qvm-start $F
  r qvm-ls --raw-data --fields name,state $F
  quiet qvm-shutdown --wait $F
  echo "### 2. backend writes a non-hex interfaces value"
  usbwr $B ':zz0101:'
  r qvm-usb list
  r qvm-usb list $B
  r qvm-start $F
  r qvm-ls --raw-data --fields name,state $F
  quiet qvm-shutdown --wait $F
  echo "### 3. upper-case and over-long values (listing only)"
  usbwr $B ':E00101:'
  r qvm-usb list $B
  usbwr $B ':03010100:'
  r qvm-usb list $B
  echo "### qubesd journal for this test"
  journalctl -u qubesd --since "@$J0" --no-pager | grep -E "protocol error|Start failed|Traceback|ProtocolError|too long" | sed 's/^/    /'
  echo "### cleanup"
  usbwr $B ':030101:'
  quiet qvm-usb unassign $F $B:1-1
  usbclear $B
  r qvm-usb list $B
}

blk_setup() {
  inq $B 'losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"'
}
blk_ro() { inq $B 'blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"'; }
blk_rw() { inq $B 'blockdev --setrw /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"'; }
backing() { inq $B 'echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"'; }
st() { echo "[$(date -u +%T)] $1: qvm-block list: [$(qvm-block list $B | grep loop1 | sed 's/.*rw.img *//')]  vbd in $G: $(xl block-list $G 2>/dev/null | grep -c '^51840')  vbd in $F: $(xl block-list $F 2>/dev/null | grep -c '^51840')"; }

f03() { # required block assignments
  local J0=$(date +%s)
  echo "##### EXP-U2-03: block device assigned with --required"
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1; quiet qvm-block detach $G $B:loop1
  blk_setup
  echo "### A. device that its backend reports read-only (QubesDB mode=r)"
  blk_ro
  echo "## A1. manual attach (reference behaviour)"
  r qvm-start $F
  r qvm-block attach $F $B:loop1 -o read-only=no
  r qvm-block attach $F $B:loop1
  r qvm-block list $B
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"'
  backing
  r qvm-block detach $F $B:loop1
  quiet qvm-shutdown --wait $F
  echo "## A2. the same device as a required assignment"
  r qvm-block assign --required $F $B:loop1
  r qvm-start $F
  r qvm-block list $B
  echo "\$ virsh -c xen dumpxml $F   (disk element of loop1)"; virsh -c xen dumpxml $F | awk '/<disk /{b=""} {b=b $0 "\n"} /<\/disk>/{if (b ~ /loop1/) printf "%s", b}'
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E "error|copied"'
  backing
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1
  echo "### B. writable device in use by $G, then $F (required assignment for the same device) is started"
  blk_rw
  inq $B 'echo RW-ORIGINAL | dd of=/dev/loop1 conv=notrunc status=none; sync'
  r qvm-block attach $G $B:loop1
  sleep 3
  inq $G 'mkfs.ext4 -q -F /dev/xvdi && mkdir -p /mnt/t && mount /dev/xvdi /mnt/t && echo data-of-b2 > /mnt/t/file && sync && findmnt -n -o SOURCE,TARGET,FSTYPE /mnt/t'
  st "before"
  r qvm-block assign --required $F $B:loop1
  r qvm-start $F
  sleep 8
  st "after qvm-start $F"
  r qvm-ls --raw-data --fields name,state $F $G
  inq $G 'ls -l /dev/xvdi 2>&1; echo more-from-b2 > /mnt/t/more; sync; cat /mnt/t/more; dmesg | grep -E "xvdi|vbd-51840|I/O error" | tail -4'
  qvm-check -q --running $F 2>/dev/null && inq $F 'lsblk -no NAME,RO,SIZE,FSTYPE /dev/xvdi 2>&1'
  echo "### qubesd journal for this test"
  journalctl -u qubesd --since "@$J0" --no-pager | grep -E "Start failed|already attached|only read-only|Traceback" | sed 's/^/    /'
  echo "### cleanup"
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1
  quiet qvm-run -p -u root $G 'umount -l /mnt/t'
  quiet qvm-block detach $G $B:loop1
  r qvm-block list $B
}

f03reg() { # normal use with the patched package
  echo "##### EXP-U2-03 regression: normal block device use"
  quiet qvm-shutdown --wait $F
  blk_setup
  echo "### R1. manual read-write attach, write, detach"
  r qvm-start $F
  r qvm-block attach $F $B:loop1
  r qvm-block list $B
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo MANUAL-RW-- | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync'
  backing
  r qvm-block detach $F $B:loop1
  echo "### R2. manual attach with --ro"
  r qvm-block attach --ro $F $B:loop1
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"'
  r qvm-block detach $F $B:loop1
  quiet qvm-shutdown --wait $F
  echo "### R3. required assignment of a free writable device: qube starts, device is writable; restart works"
  r qvm-block assign --required $F $B:loop1
  r qvm-start $F
  r qvm-block list $B
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; echo REQUIRED-RW | dd of=/dev/xvdi conv=notrunc oflag=direct status=none; sync'
  backing
  r qvm-shutdown --wait $F
  r qvm-start $F
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; head -c 11 /dev/xvdi; echo'
  quiet qvm-shutdown --wait $F
  echo "### R4. required assignment with read-only=yes on a writable device"
  quiet qvm-block unassign $F $B:loop1
  r qvm-block assign --required --ro $F $B:loop1
  r qvm-start $F
  inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"'
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1
  echo "### R5. auto-attach assignment still attaches at start"
  r qvm-block assign $F $B:loop1
  r qvm-start $F
  sleep 3
  r qvm-block list $B
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1
  r qvm-block list $B
}

f05() {
  echo "##### EXP-U2-05: qubesadmin Pool.ephemeral_volatile"
  r qvm-pool add e2e-u2v-pool file -o dir_path=/var/lib/qubes/e2e-u2v-pool -o ephemeral_volatile=True
  echo "\$ qvm-pool info vm-pool | grep ephemeral; qvm-pool info e2e-u2v-pool | grep ephemeral"
  qvm-pool info vm-pool | grep ephemeral; qvm-pool info e2e-u2v-pool | grep ephemeral
  r python3 $D/e2e/t05.py
  r qvm-pool set e2e-u2v-pool -o ephemeral_volatile=False
  r python3 $D/e2e/t05.py
  r qvm-pool remove e2e-u2v-pool
  rmdir /var/lib/qubes/e2e-u2v-pool 2>/dev/null
  r qvm-pool list
}
