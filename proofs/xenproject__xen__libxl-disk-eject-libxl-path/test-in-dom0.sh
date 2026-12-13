#!/bin/bash
set -u
LABEL="$1"
DO_REGRESS="${2:-no}"
echo "================================================================"
echo "=== $LABEL $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ==="
cp /tmp/libxenlight.so.4.23.0 /usr/lib/libxenlight.so.4.23.0
cp /tmp/xl /usr/sbin/xl
chmod 755 /usr/lib/libxenlight.so.4.23.0 /usr/sbin/xl
ldconfig
sha256sum /usr/lib/libxenlight.so.4.23.0 /usr/sbin/xl
xl info | grep -E "xen_version|xen_extra"

dd if=/dev/zero of=/tmp/cd1.iso bs=1M count=1 2>/dev/null
dd if=/dev/zero of=/tmp/cd2.iso bs=1M count=1 2>/dev/null

for n in hvm-cd-test hvm-benign-cd hvm-empty-cd hvm-phy-cd; do xl destroy "$n" 2>/dev/null || true; done
rm -f /tmp/hvm-*.log /var/log/xen/xl-hvm-*.log /var/log/xen/qemu-dm-hvm-*.log

cat > /tmp/hvm-cd-test.cfg <<EOF
name = "hvm-cd-test"
type = "hvm"
vcpus = 1
memory = 512
vga = "none"
nographic = 1
timer_mode = "one_missed_tick_pending"
serial = "file:/tmp/hvm-cd-test.log"
kernel = "/boot/vmlinuz-6.8.0-147-generic"
ramdisk = "/tmp/guest-initrd-fixed.img"
cmdline = "console=ttyS0,115200n8 earlyprintk=serial,ttyS0,115200 iomem=relaxed no_timer_check clocksource=jiffies"
hpet = 0
disk = [ "file:/tmp/cd1.iso,hdc:cdrom,r" ]
EOF

echo "--- [1] xl create HVM guest with ISO CD-ROM (hdc:cdrom, qdisk) ---"
xl create /tmp/hvm-cd-test.cfg
D=$(xl domid hvm-cd-test)
sleep 1
XLPID=$(sed -n 's/.*\[pid \([0-9]*\)\].*/\1/p' /var/log/xen/xl-hvm-cd-test.log | tail -1)
echo "domid=$D xl_monitor_pid=$XLPID"
ps -fp "$XLPID" 2>&1 || true

echo "--- [2] XenStore permissions on frontend vs /libxl ---"
xenstore-ls -fp /local/domain/$D/device/vbd/5632
xenstore-ls -fp /libxl/$D/device/vbd/5632

READY=0
for i in $(seq 1 150); do
  if [ "$(xenstore-read /local/domain/$D/data/guest_ready 2>/dev/null)" = "1" ]; then READY=1; break; fi
  sleep 1
done
echo "guest_ready=$READY after ${i}s"
if [ "$READY" != "1" ]; then
  echo "--- Guest did not boot cleanly; diagnostics ---"
  xl list
  tail -30 /tmp/hvm-cd-test.log 2>&1 || true
  cat /var/log/xen/xl-hvm-cd-test.log 2>&1 || true
  xl destroy hvm-cd-test 2>/dev/null || true
  exit 1
fi

echo "--- [3] Unprivileged HVM guest overwrites its own frontend/backend and writes eject ---"
dmesg -C || true
gcmd hvm-cd-test 30 "ls -la /dev/xen/xenbus; which xenstore-write xenstore-read; xenstore-write device/vbd/5632/backend /local/domain/99/backend/qdisk/$D/5632 && echo GUEST_WROTE_BACKEND=\$(xenstore-read device/vbd/5632/backend) && xenstore-write device/vbd/5632/eject eject && echo GUEST_WROTE_EJECT=1"
sleep 2

echo "--- [4] Observe dom0 xl monitor daemon & XenStore after guest eject ---"
if [ -n "$XLPID" ] && kill -0 "$XLPID" 2>/dev/null; then
  echo "XL_MONITOR_STATUS=ALIVE (pid=$XLPID)"
else
  echo "XL_MONITOR_STATUS=DEAD_CRASHED (was pid=$XLPID)"
fi
echo "dmesg segfault lines:"
dmesg | grep -iE "segfault|trap|xl|libxenlight" | tail -10 || true
echo "/libxl/$D/device/vbd/5632/params now: $(xenstore-read /libxl/$D/device/vbd/5632/params 2>&1)"
echo "/local/domain/0/backend/qdisk/$D/5632/params now: $(xenstore-read /local/domain/0/backend/qdisk/$D/5632/params 2>&1)"
echo "/local/domain/$D/device/vbd/5632/eject now: [$(xenstore-read /local/domain/$D/device/vbd/5632/eject 2>&1)]"
echo "/local/domain/99 check (must not exist): $(xenstore-ls /local/domain/99 2>&1)"
echo "xl-hvm-cd-test.log:"
cat /var/log/xen/xl-hvm-cd-test.log 2>&1 || true

if [ "$DO_REGRESS" = "yes" ]; then
  echo "--- [5] MUST-KEEP-WORKING REGRESSION CHECKS (while hvm-cd-test is alive) ---"
  echo "5a. xl cd-insert hvm-cd-test hdc /tmp/cd2.iso:"
  xl cd-insert hvm-cd-test hdc /tmp/cd2.iso && echo "CD_INSERT_RC=0" || echo "CD_INSERT_RC=$?"
  echo "params after cd-insert: libxl=$(xenstore-read /libxl/$D/device/vbd/5632/params) be=$(xenstore-read /local/domain/0/backend/qdisk/$D/5632/params)"
  echo "5b. xl cd-eject hvm-cd-test hdc:"
  xl cd-eject hvm-cd-test hdc && echo "CD_EJECT_RC=0" || echo "CD_EJECT_RC=$?"
  echo "params after cd-eject: libxl=[$(xenstore-read /libxl/$D/device/vbd/5632/params)] be=[$(xenstore-read /local/domain/0/backend/qdisk/$D/5632/params)]"
  echo "5c. xl cd-insert again + benign guest-initiated eject (unmodified frontend/backend):"
  xl cd-insert hvm-cd-test hdc /tmp/cd1.iso
  gcmd hvm-cd-test 30 "xenstore-write device/vbd/5632/backend /local/domain/0/backend/qdisk/$D/5632 && xenstore-write device/vbd/5632/eject eject && echo BENIGN_EJECT=1"
  sleep 2
  kill -0 "$XLPID" 2>/dev/null && echo "XL_MONITOR_AFTER_BENIGN_EJECT=ALIVE" || echo "XL_MONITOR_AFTER_BENIGN_EJECT=DEAD"
  echo "params after benign guest eject: libxl=[$(xenstore-read /libxl/$D/device/vbd/5632/params)] be=[$(xenstore-read /local/domain/0/backend/qdisk/$D/5632/params)]"
  echo "5d. xl shutdown/destroy cleans up monitor cleanly:"
  xl destroy hvm-cd-test
  sleep 2
  kill -0 "$XLPID" 2>/dev/null && echo "XL_MONITOR_AFTER_DESTROY=STILL_ALIVE" || echo "XL_MONITOR_AFTER_DESTROY=EXITED_CLEANLY"
  cat /var/log/xen/xl-hvm-cd-test.log 2>&1 || true

  echo "5e. HVM guest with EMPTY CD-ROM (,raw,hdc:cdrom,r) xl create + cd-insert:"
  cat > /tmp/hvm-empty-cd.cfg <<EOF2
name = "hvm-empty-cd"
type = "hvm"
vcpus = 1
memory = 512
vga = "none"
nographic = 1
timer_mode = "one_missed_tick_pending"
serial = "file:/tmp/hvm-empty-cd.log"
kernel = "/boot/vmlinuz-6.8.0-147-generic"
ramdisk = "/tmp/guest-initrd-fixed.img"
cmdline = "console=ttyS0,115200n8 earlyprintk=serial,ttyS0,115200 iomem=relaxed no_timer_check clocksource=jiffies"
hpet = 0
disk = [ ",raw,hdc:cdrom,r" ]
EOF2
  xl create /tmp/hvm-empty-cd.cfg && echo "EMPTY_CD_CREATE_RC=0" || echo "EMPTY_CD_CREATE_RC=$?"
  D2=$(xl domid hvm-empty-cd)
  XLPID2=$(sed -n 's/.*\[pid \([0-9]*\)\].*/\1/p' /var/log/xen/xl-hvm-empty-cd.log | tail -1)
  echo "empty cd domid=$D2 xl_pid=$XLPID2 dev=$(xenstore-read /libxl/$D2/device/vbd/5632/dev)"
  kill -0 "$XLPID2" 2>/dev/null && echo "EMPTY_CD_XL_MONITOR=ALIVE" || echo "EMPTY_CD_XL_MONITOR=DEAD"
  xl cd-insert hvm-empty-cd hdc /tmp/cd1.iso && echo "EMPTY_CD_INSERT_RC=0" || echo "EMPTY_CD_INSERT_RC=$?"
  echo "empty cd params after insert: $(xenstore-read /libxl/$D2/device/vbd/5632/params)"
  xl destroy hvm-empty-cd

  echo "5f. HVM guest with PHY CD-ROM (loop device) xl create + guest eject:"
  LOOP=$(losetup --find --show /tmp/cd1.iso)
  cat > /tmp/hvm-phy-cd.cfg <<EOF3
name = "hvm-phy-cd"
type = "hvm"
vcpus = 1
memory = 512
vga = "none"
nographic = 1
timer_mode = "one_missed_tick_pending"
serial = "file:/tmp/hvm-phy-cd.log"
kernel = "/boot/vmlinuz-6.8.0-147-generic"
ramdisk = "/tmp/guest-initrd-fixed.img"
cmdline = "console=ttyS0,115200n8 earlyprintk=serial,ttyS0,115200 iomem=relaxed no_timer_check clocksource=jiffies"
hpet = 0
disk = [ "phy:$LOOP,hdc:cdrom,r" ]
EOF3
  xl create /tmp/hvm-phy-cd.cfg && echo "PHY_CD_CREATE_RC=0" || echo "PHY_CD_CREATE_RC=$?"
  D3=$(xl domid hvm-phy-cd)
  XLPID3=$(sed -n 's/.*\[pid \([0-9]*\)\].*/\1/p' /var/log/xen/xl-hvm-phy-cd.log | tail -1)
  echo "phy cd domid=$D3 xl_pid=$XLPID3 dev=$(xenstore-read /libxl/$D3/device/vbd/5632/dev) type=$(xenstore-read /libxl/$D3/device/vbd/5632/type)"
  kill -0 "$XLPID3" 2>/dev/null && echo "PHY_CD_XL_MONITOR=ALIVE" || echo "PHY_CD_XL_MONITOR=DEAD"
  xl cd-eject hvm-phy-cd hdc && echo "PHY_CD_EJECT_RC=0" || echo "PHY_CD_EJECT_RC=$?"
  xl destroy hvm-phy-cd
  losetup -d "$LOOP"
else
  xl destroy hvm-cd-test 2>/dev/null || true
fi
