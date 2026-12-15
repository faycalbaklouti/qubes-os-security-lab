#!/bin/bash
# Nested Qubes OS 4.3.2 check (lane USBIP-YL): qubes-usb-proxy attach/detach of a USB mass-storage
# gadget, with a stock rebuild and a patched rebuild ("usbip: vhci: reject out-of-range ISO IN
# response frames") of vhci-hcd for the VM kernel. Throwaway qubes only; no system qube is changed.
set -u
L=/root/completion-20261212/USBIP-YL
FE=e2e-usbipyl-fe
BE=e2e-usbipyl-be
mkdir -p $L
exec >>$L/nested.log 2>&1
step() { echo; echo "=== $(date -u +%FT%TZ) $*"; }
run() { local q=$1; shift; timeout 1200 qvm-run -p --no-gui -u root "$q" "$@"; echo "[rc=$?]"; }
cleanup() {
  step cleanup
  qvm-check --running -q $BE && run $BE 'cd /sys/kernel/config/usb_gadget/g1 2>/dev/null && { echo "" > UDC; rm -f configs/c.1/mass_storage.0; rmdir configs/c.1 functions/mass_storage.0 strings/0x409; cd ..; rmdir g1; }; echo gadget-removed'
  qvm-shutdown --wait --timeout 300 $FE $BE
  qvm-remove -f $FE $BE
  qvm-check $FE 2>&1; qvm-check $BE 2>&1
  echo "== end $(date -u +%FT%TZ)"
}
trap cleanup EXIT
step "start dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
rpm -q qubes-usb-proxy-dom0 qubes-core-dom0 kernel-qubes-vm xen-hypervisor
xl info | grep -E '^xen_version'
for q in $BE $FE; do
  qvm-check -q $q 2>/dev/null && { qvm-shutdown --wait --timeout 120 $q; qvm-remove -f $q; }
  qvm-create --class AppVM --template fedora-44-xfce --label red $q || exit 1
  qvm-prefs $q memory 1000; qvm-prefs $q maxmem 1600; qvm-prefs $q vcpus 2; qvm-prefs $q qrexec_timeout 600
  qvm-prefs $q netvm ''
done
echo "netvm BE=[$(qvm-prefs $BE netvm)] FE=[$(qvm-prefs $FE netvm)] (no network needed; the lab's sys-firewall failed to add a vif at 06:55)"
step "start qubes"
qvm-start $BE || exit 1
qvm-start $FE || exit 1
echo "FE kernel=$(qvm-prefs $FE kernel) BE kernel=$(qvm-prefs $BE kernel)"
step "backend: dummy_hcd mass-storage gadget"
run $BE 'uname -r; rpm -q qubes-usb-proxy; modprobe dummy_hcd && modprobe libcomposite && modprobe usb_f_mass_storage && echo GADGET_MODS_OK'
run $BE 'set -e; dd if=/dev/urandom of=/root/msc.img bs=1M count=8 status=none; sha256sum /root/msc.img | tee /root/msc.sha; cd /sys/kernel/config/usb_gadget; mkdir g1; cd g1; echo 0x1209 > idVendor; echo 0x7504 > idProduct; mkdir -p strings/0x409; echo lab > strings/0x409/manufacturer; echo usbipyl-msc > strings/0x409/product; mkdir configs/c.1 functions/mass_storage.0; echo /root/msc.img > functions/mass_storage.0/lun.0/file; ln -s functions/mass_storage.0 configs/c.1/; ls /sys/class/udc; ls /sys/class/udc | head -1 > UDC; sleep 5; for d in /sys/bus/usb/devices/*; do [ -f $d/idVendor ] && echo "$(basename $d) $(cat $d/idVendor):$(cat $d/idProduct)"; done; true'
DEV=""
for i in $(seq 1 30); do
  DEV=$(qvm-usb list 2>/dev/null | awk -v be="$BE" 'index($1, be":")==1 {print $1; exit}')
  [ -n "$DEV" ] && break
  sleep 2
done
qvm-usb list
echo "DEV=$DEV"
[ -n "$DEV" ] || exit 1
step "frontend: build stock and patched vhci-hcd for the running VM kernel"
qvm-run -p -u root $FE 'cat > /root/vhci-618-src.tgz' < $L/vhci-618-src.tgz
qvm-run -p -u root $FE 'cat > /root/fe_check.sh; chmod +x /root/fe_check.sh' < $L/fe_check.sh
run $FE '/root/fe_check.sh build'
for v in stock yl; do
  step "load $v module"
  run $FE "/root/fe_check.sh load $v"
  for n in 1 2; do
    step "attach $v round $n"
    timeout 600 qvm-usb attach $FE $DEV; echo "attach rc=$?"
    run $FE "/root/fe_check.sh read $v"
    qvm-usb list $BE
    timeout 300 qvm-usb detach $FE $DEV; echo "detach rc=$?"
    sleep 3
  done
done
step "results"
run $BE 'cat /root/msc.sha'
run $FE '/root/fe_check.sh dmesg'
