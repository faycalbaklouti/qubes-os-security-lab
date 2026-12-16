#!/bin/bash
set -u
W=/srv/build/xen-audit
D=/root/xen-audit
LS=$W/labssh.sh
OUT=$W/lab/11-pvprobe
mkdir -p $OUT
tar -C $W -cf - xtf/tests/pvprobe/test-pv64-pvprobe xtf/tests/selftest/test-hvm64-selftest xtf/tests/hvmmsr/test-hvm64-hvmmsr bin/settarget | $LS "mkdir -p $D && tar -C $D -xf -"
$LS 'bash -s' > $OUT/run.log 2>&1 << 'DOM0'
set -u
D=/root/xen-audit
cd $D
echo "== lab dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor xen-libs
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
sha256sum $D/xtf/tests/pvprobe/test-pv64-pvprobe $D/bin/settarget
cat > target.cfg << CFG
name = "probe-target"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "$D/xtf/tests/selftest/test-hvm64-selftest"
device_model_version = "qemu-xen"
device_model_stubdomain_override = 1
vga = "none"
on_reboot = "destroy"
CFG
xl create -p target.cfg; echo "xl create target rc=$?"
T=$(xl domid probe-target)
DM=$(xl domid probe-target-dm 2>/dev/null || echo none)
echo "target domid=$T stubdomain=$DM"
xl list | grep -E 'Name|probe'
[ "$DM" != none ] && echo "stubdom /libxl type: $(xenstore-read /libxl/$DM/type) target: $(xenstore-read /local/domain/$DM/target)"

run_probe() { # name extra settarget(0/1)
  local name=$1 extra=$2 st=$3
  cat > $name.cfg << CFG
name = "$name"
type = "pv"
vcpus = 1
memory = 64
kernel = "$D/xtf/tests/pvprobe/test-pv64-pvprobe"
extra = "$extra"
on_reboot = "destroy"
on_poweroff = "destroy"
CFG
  rm -f /var/log/xen/console/guest-$name.log
  xl create -p $name.cfg >/dev/null; local P=$(xl domid $name)
  echo "== $name domid=$P extra='$extra' set_target=$st"
  if [ "$st" = 1 ]; then $D/bin/settarget $P $T; fi
  xl unpause $P
  for i in $(seq 1 30); do xl domid $name >/dev/null 2>&1 || break; sleep 1; done
  xl destroy $name 2>/dev/null
  sleep 1
  cat /var/log/xen/console/guest-$name.log 2>/dev/null | sed -e 's/^/  | /'
}
run_probe probe-pv-plain "mode=nodm" 0
run_probe probe-pv-nodm "target=$T mode=nodm" 0
run_probe probe-pv-dm "target=$T mode=dm" 1
echo "== xl dmesg tail"; xl dmesg | tail -40
xl destroy probe-target 2>/dev/null; sleep 2; xl list | grep -c probe
echo "== done $(date -u +%FT%TZ)"
DOM0
echo "exit $?"
