#!/bin/bash
# EXP-U20: record the QEMU device set that a Qubes OS 4.3.2 HVM really gets from its
# Linux stubdomain. Read-only checks plus throwaway qubes e2e-exp-u20-* that are removed
# at the end. Run in dom0 of perf3bm (bare metal, KSM off).
set -u
L=/root/e2e/exp-u20
mkdir -p "$L"
NET=e2e-exp-u20-net
HVM=e2e-exp-u20-hvm
HVMK=e2e-exp-u20-hvmk

echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q xen xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full qubes-core-dom0 libvirt-daemon-driver-libxl

capture() {
  local tag=$1 vm=$2 out=$L/$1
  mkdir -p "$out"
  local domid dmid vmpath
  domid=$(xl domid "$vm")
  dmid=$(xl domid "$vm-dm")
  echo "== capture $tag vm=$vm domid=$domid stubdom=$dmid $(date -u +%FT%TZ)"
  xl list > "$out/xl-list.txt"
  qvm-prefs "$vm" > "$out/qvm-prefs.txt" 2>&1
  qvm-features "$vm" > "$out/qvm-features.txt" 2>&1
  vmpath=$(xenstore-read "/local/domain/$domid/vm")
  # same order as the stubdom init script: xenstore-list -p | sort
  xenstore-read $(xenstore-list -p "$vmpath/image/dm-argv" | sort) > "$out/dm-argv.txt" 2>&1
  echo "-- dm-argv ($(wc -l < "$out/dm-argv.txt") lines)"
  cat "$out/dm-argv.txt"
  virsh -c xen:/// dumpxml "$vm" > "$out/libvirt.xml" 2>&1
  for c in "info version" "info qtree" "info pci" "info mtree -f" "info usb" "info block" "info chardev"; do
    f="$out/hmp-$(echo "$c" | tr ' ' '_').txt"
    timeout 60 xl qemu-monitor-command "$domid" "$c" > "$f" 2>&1
    echo "hmp rc=$? '$c' -> $(wc -l < "$f") lines"
  done
  # the stubdom init runs with set -x, so the console log has the exact qemu command line
  grep -a -n "qemu -sandbox" "/var/log/xen/console/guest-$vm-dm.log" | tail -1 > "$out/stubdom-qemu-cmdline.txt" 2>&1
  tail -c 20000 "/var/log/xen/console/guest-$vm-dm.log" > "$out/stubdom-console-tail.txt" 2>&1
}

stop_vm() { timeout 60 qvm-kill "$1" >/dev/null 2>&1; sleep 3; }

# throwaway network provider so the HVM gets an emulated NIC (perf3bm has no sys-net)
qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property provides_network=True --property memory=400 --property maxmem=400 "$NET"
qvm-prefs "$NET" netvm ''
qvm-create --class StandaloneVM --label red --property virt_mode=hvm --property kernel='' \
  --property memory=400 --property maxmem=400 "$HVM"
qvm-prefs "$HVM" netvm "$NET"

echo "== V1 default StandaloneVM HVM (no kernel, SeaBIOS)"
timeout 240 qvm-start "$HVM"; echo "qvm-start rc=$?"; sleep 15
capture v1-hvm-default "$HVM"; stop_vm "$HVM"

echo "== V2 full stubdom: audio-model ich6 + stubdom-qrexec (opt-in)"
qvm-prefs "$HVM" audiovm ''
qvm-features "$HVM" audio-model ich6
qvm-features "$HVM" stubdom-qrexec 1
timeout 240 qvm-start "$HVM"; echo "qvm-start rc=$?"; sleep 25
capture v2-hvm-full-audio-qrexec "$HVM"; stop_vm "$HVM"
qvm-features --unset "$HVM" audio-model
qvm-features --unset "$HVM" stubdom-qrexec

echo "== V3 boot with --cdrom (install media, opt-in per start)"
truncate -s 4M "$L/blank.iso"
timeout 240 qvm-start --cdrom="dom0:$L/blank.iso" "$HVM"; echo "qvm-start rc=$?"; sleep 15
capture v3-hvm-cdrom "$HVM"; stop_vm "$HVM"

echo "== V4 HVM AppVM with the Qubes kernel (like default sys-net / sys-usb)"
qvm-create --class AppVM --template fedora-44-xfce --label red --property virt_mode=hvm \
  --property memory=800 --property maxmem=800 "$HVMK"
qvm-prefs "$HVMK" netvm "$NET"
timeout 300 qvm-start "$HVMK"; echo "qvm-start rc=$?"; sleep 5
capture v4-appvm-hvm-kernel "$HVMK"; stop_vm "$HVMK"

echo "== V5 video-model cirrus (opt-in)"
qvm-features "$HVM" video-model cirrus
timeout 240 qvm-start "$HVM"; echo "qvm-start rc=$?"; sleep 15
capture v5-hvm-cirrus "$HVM"; stop_vm "$HVM"

echo "== cleanup"
for v in "$HVMK" "$HVM" "$NET"; do stop_vm "$v"; timeout 120 qvm-remove -f "$v"; echo "removed $v rc=$?"; done
rm -f "$L/blank.iso"
qvm-ls --raw-data --fields NAME,STATE | grep e2e-exp-u20 || echo "no e2e-exp-u20 qubes left"
echo "== DONE $(date -u +%FT%TZ)"
