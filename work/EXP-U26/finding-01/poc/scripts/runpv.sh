#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
D=/root/completion-20261212/EXP-U26
LS=$W/labssh.sh
OUT=$W/lab/11-pvprobe
mkdir -p $OUT
tar -C $W -cf - xtf/tests/expu26-pvprobe/test-pv64-expu26-pvprobe xtf/tests/selftest/test-hvm64-selftest xtf/tests/expu26-hvmmsr/test-hvm64-expu26-hvmmsr bin/expu26-settarget | $LS "mkdir -p $D && tar -C $D -xf -"
$LS 'bash -s' > $OUT/run.log 2>&1 << 'DOM0'
set -u
D=/root/completion-20261212/EXP-U26
cd $D
echo "== lab dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor xen-libs
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
sha256sum $D/xtf/tests/expu26-pvprobe/test-pv64-expu26-pvprobe $D/bin/expu26-settarget
cat > target.cfg << CFG
name = "e2e-u26-target"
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
T=$(xl domid e2e-u26-target)
DM=$(xl domid e2e-u26-target-dm 2>/dev/null || echo none)
echo "target domid=$T stubdomain=$DM"
xl list | grep -E 'Name|e2e-u26'
[ "$DM" != none ] && echo "stubdom /libxl type: $(xenstore-read /libxl/$DM/type) target: $(xenstore-read /local/domain/$DM/target)"

run_probe() { # name extra settarget(0/1)
  local name=$1 extra=$2 st=$3
  cat > $name.cfg << CFG
name = "$name"
type = "pv"
vcpus = 1
memory = 64
kernel = "$D/xtf/tests/expu26-pvprobe/test-pv64-expu26-pvprobe"
extra = "$extra"
on_reboot = "destroy"
on_poweroff = "destroy"
CFG
  rm -f /var/log/xen/console/guest-$name.log
  xl create -p $name.cfg >/dev/null; local P=$(xl domid $name)
  echo "== $name domid=$P extra='$extra' set_target=$st"
  if [ "$st" = 1 ]; then $D/bin/expu26-settarget $P $T; fi
  xl unpause $P
  for i in $(seq 1 30); do xl domid $name >/dev/null 2>&1 || break; sleep 1; done
  xl destroy $name 2>/dev/null
  sleep 1
  cat /var/log/xen/console/guest-$name.log 2>/dev/null | sed -e 's/^/  | /'
}
run_probe e2e-u26-pv-plain "mode=nodm" 0
run_probe e2e-u26-pv-nodm "target=$T mode=nodm" 0
run_probe e2e-u26-pv-dm "target=$T mode=dm" 1
echo "== xl dmesg tail"; xl dmesg | tail -40
xl destroy e2e-u26-target 2>/dev/null; sleep 2; xl list | grep -c e2e-u26
echo "== done $(date -u +%FT%TZ)"
DOM0
echo "exit $?"
