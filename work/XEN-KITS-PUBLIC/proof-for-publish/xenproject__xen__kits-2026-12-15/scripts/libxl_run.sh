#!/bin/bash
# usage: libxl_run.sh <inst> <port> <xentag> <outdir>
set -uo pipefail
LANE=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; P=$4
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host=$(hostname -s) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag start=$(date -u +%FT%TZ)" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
tar -C "$LANE/xtf" -cf - tests/selftest | $SSH "mkdir -p /root/e2e/xtf && tar -C /root/e2e/xtf -xf -"
$SSH "bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_changeset"
sha256sum /usr/sbin/xl /usr/lib/libxenlight.so.* 2>/dev/null | head -3
dd if=/dev/zero of=/tmp/cd1.iso bs=1M count=1 2>/dev/null
for mode in plain spoofed; do
  name="hvm-cd-$mode"
  sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g; s|^name=.*|name=\"$name\"|" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/$name.cfg
  echo 'disk = [ "file:/tmp/cd1.iso,hdc:cdrom,r" ]' >> /tmp/$name.cfg
  echo "=== $mode: xl create -p (domain stays paused; xl's monitor registers the eject watch) ==="
  xl create -p /tmp/$name.cfg
  D=$(xl domid $name)
  sleep 3
  MON=$(pgrep -f "xl create -p /tmp/$name.cfg" | head -1)
  echo "domid=$D xl_monitor_pid=$MON"
  xenstore-ls -fp /local/domain/$D/device/vbd/5632 | grep -E "/backend =|/eject|/dev ="
  xenstore-ls -fp /libxl/$D/device/vbd/5632 | grep -E "/backend =|/dev ="
  dmesg -C
  if [ "$mode" = spoofed ]; then
    echo "--- write device/vbd/5632/backend (owned by domain $D) ---"
    xenstore-write /local/domain/$D/device/vbd/5632/backend /local/domain/99/backend/qdisk/$D/5632
  fi
  echo "--- write device/vbd/5632/eject = eject ---"
  xenstore-write /local/domain/$D/device/vbd/5632/eject eject
  sleep 3
  if [ -n "$MON" ] && kill -0 "$MON" 2>/dev/null; then echo "XL_MONITOR=ALIVE"; else echo "XL_MONITOR=DEAD"; fi
  dmesg | grep -E "segfault" | tail -2
  echo "/local/domain/99: $(xenstore-ls /local/domain/99 2>&1 | head -1)"
  xl destroy $name
done
xl list
DOM0
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo "DONE $(date -u +%FT%TZ)" >> "$LOG"
