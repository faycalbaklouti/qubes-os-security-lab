#!/bin/bash
# EXP-U25-ver, finding 02 (qubes-issues#7000 on a Btrfs install), fourth arm.
# QubesOS/qubes-core-admin-linux#246 (open draft by another contributor, head 821b1e47) fixes the same bug with a
# different rule. It is built unchanged on tag v4.3.26 (release 1.3.pr246) and goes through the same PoC as arms 1-3.
# Then #246, our 3-line variant and the official package go through the cases where the rules differ.
# The official signed package is restored at the end.
set -u
R=/root/ver; I=/root/ver-img; X=/root/ver-excl
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
P246=$R/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
OURS=$R/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
V=e2e-u25v-victim; RD=e2e-u25v-reader
hdr() { echo; echo "================ $* ================"
  echo "where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "package: $(rpm -q qubes-core-dom0-linux)   rules sha256: $(sha256sum $RULES | cut -c1-16)   rpm -V: $(rpm -V qubes-core-dom0-linux >/dev/null 2>&1 && echo clean || echo CHANGED)"; }
blk() { qvm-block list 2>&1 | grep -E "$1" || echo "(no matching entry)"; }
props() { udevadm info -q property -n "$1" 2>&1 | grep -E '^(DEVTYPE|QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' '; }
mkq() { qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 "$1"; }
wait_qrexec() { local i; for i in $(seq 1 120); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 120 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
inst() { rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | tail -1
  rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"
  udevadm control --reload-rules; udevadm verify $RULES 2>&1 | tail -2 | paste -sd' '; }
clean_db() { local k; for k in $(qubesdb-list /qubes-block-devices/ 2>/dev/null | grep '/desc$'); do
    qubesdb-rm "/qubes-block-devices/${k%/desc}/" 2>/dev/null || true; done; qubesdb-write /qubes-block-devices ''; udevadm settle; }

poc() {
  hdr "$1"
  stop_vm $V
  local L=() n names
  echo "## 1. attach four image files the documented way (losetup -f --show FILE)"
  for n in 1 2 3 4; do L+=("$(losetup -f --show $I/photos-$n.img)"); done
  udevadm settle; sleep 1; echo "loops: ${L[*]}"
  names=$(printf '%s|' "${L[@]#/dev/}"); names="dom0:(${names%|}) "
  blk "$names"
  echo "## 2. detach them (losetup -d)"
  losetup -d "${L[@]}"; udevadm settle; sleep 1
  echo "udev properties of ${L[0]} after detach: $(props ${L[0]})"
  echo "qvm-block list after detach:"; blk "$names"
  local stale; stale=$(qvm-block list 2>&1 | grep -cE "$names")
  echo "## 3. start a qube; its volumes take the lowest free loop numbers"
  timeout 900 qvm-start $V; echo "victim start rc=$?"
  wait_qrexec $V; echo "victim qrexec ready rc=$?"
  udevadm settle; sleep 1
  losetup -l -n -O NAME,BACK-FILE | grep -E "$V|vm-kernels" | sort
  echo "qvm-block list now:"; blk "$names"
  local v; v=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="$V/private" 'index($2, q) {print $1; exit}'); v=${v#/dev/}
  echo "## 4. the victim's private volume is ${v:-?}; try to attach dom0:$v to another qube (read-only)"
  local arc saw=nothing
  qvm-block attach --ro $RD "dom0:$v" 2>&1; arc=$?; echo "attach rc=$arc"
  if [ $arc -eq 0 ]; then
    sleep 3
    saw=$(timeout 120 qvm-run -p -u root $RD 'lsblk -dno NAME,SIZE,RO /dev/xvdi; mkdir -p /mnt/v; mount -o ro,noload /dev/xvdi /mnt/v 2>&1 && cat /mnt/v/ver-marker.txt; umount /mnt/v 2>/dev/null' 2>&1 | tr -d '\r' | paste -sd' ')
    qvm-block detach $RD "dom0:$v" 2>&1
  fi
  echo "RESULT [$1]: stale entries after losetup -d = $stale of 4; attach of dom0:$v rc=$arc; the other qube read: $saw"
  stop_vm $V
}

part_case() {  # $1 = label, $2 = image path
  local L N
  echo "-- $1: $2"
  L=$(losetup -P -f --show "$2"); N=${L#/dev/}; udevadm settle; sleep 1
  echo "   $L: $(props $L)"
  echo "   ${L}p1: $(props ${L}p1)"
  echo "   qvm-block:"; blk "dom0:${N}(p1)? "
  losetup -d $L; udevadm settle; sleep 1
  echo "   after losetup -d:"; blk "dom0:${N}(p1)? "
}

cases() {
  hdr "$1: cases where the rules differ"
  stop_vm $V
  local F N
  F=$(losetup -f); N=${F#/dev/}
  echo "-- D1 add event (what every boot sends) on a loop node that has no backing file: $F"
  udevadm trigger --action=add --subsystem-match=block --sysname-match="$N"; udevadm settle; sleep 1
  echo "   $F: $(props $F)"
  echo "   loop nodes on this system: $(ls /dev | grep -cE '^loop[0-9]+$')"
  part_case "D2 partitioned user image (losetup -P)" $I/part.img
  part_case "D3 the same image in a directory marked .qubes-exclude-block-devices" $X/part.img
  part_case "D4 the same image under a qube's directory (path matches */appvms/*/*.img*)" /var/lib/qubes/appvms/$V/ver-part.img
  clean_db
}

echo "## TAG=VB-05-PR246 start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q qubes-core-dom0 qubes-utils systemd-udev util-linux | paste -sd' '
sha256sum $OFF $P246 $OURS
rpm -K $OFF
mkdir -p $I /mnt/ver $X; touch $X/.qubes-exclude-block-devices
for n in 1 2 3 4; do rm -f $I/photos-$n.img; truncate -s 16M $I/photos-$n.img; done
rm -f $I/part.img; truncate -s 32M $I/part.img
printf 'label: dos\nstart=2048, size=32768, type=83\n' | sfdisk -q $I/part.img
cp --sparse=always $I/part.img $X/part.img
echo "## start from the official package"
inst $OFF; clean_db
mkq $V; mkq $RD; stop_vm $V; stop_vm $RD
cp --sparse=always $I/part.img /var/lib/qubes/appvms/$V/ver-part.img
echo "## the victim writes a marker into its own private volume, then stops"
timeout 900 qvm-start $V; echo "victim start rc=$?"; wait_qrexec $V
timeout 120 qvm-run -p -u root $V 'echo VER-VICTIM-PRIVATE-MARKER > /rw/ver-marker.txt; sync; cat /rw/ver-marker.txt'
stop_vm $V
timeout 900 qvm-start $RD; echo "reader start rc=$?"; wait_qrexec $RD; echo "reader qrexec ready rc=$?"

hdr "install the build of draft PR #246 (v4.3.26 + its one commit, unchanged)"
inst $P246
diff <(rpm2cpio $OFF | cpio -i --quiet --to-stdout .$RULES) $RULES || true
poc "ARM 4: draft PR #246, unchanged: qubes-core-dom0-linux-4.3.26-1.3.pr246"
cases "draft PR #246 (1.3.pr246)"

hdr "install our 3-line variant"
inst $OURS
cases "3-line variant (1.2.u25ver)"

hdr "put the official package back"
inst $OFF
cases "official 4.3.26-1"

echo; echo "## cleanup"
rm -f /var/lib/qubes/appvms/$V/ver-part.img; rm -rf $X
stop_vm $V; stop_vm $RD; clean_db
rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"; rpm -K $OFF
losetup -l | grep -E 'ver-img|ver-excl|ver-part' || echo "no test loop left bound"
echo "qvm-block list at the end:"; qvm-block list 2>&1
echo "VB-05 DONE $(date -u +%FT%TZ)"
