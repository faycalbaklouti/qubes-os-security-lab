#!/bin/bash
# EXP-U2-sub: bare-metal before/after of the block.xml read-only change alone. Run as: flock /root/e2e/LOCK bash run-ro.sh
D=/root/e2e/exp-u2-sub
sed -e 's#^D=/root/e2e/exp-u2-ver; B=e2e-u2v-usb; F=e2e-u2v-fe; G=e2e-u2v-b2#D=/root/e2e/exp-u2-sub; B=e2e-u2s-usb; F=e2e-u2s-fe; G=e2e-u2s-b2#' $D/lib.sh > $D/lib-sub.sh
grep -q '^D=/root/e2e/exp-u2-sub; B=e2e-u2s-usb' $D/lib-sub.sh || { echo "lib rename failed"; exit 1; }
. $D/lib-sub.sh
f03a() { # case A only: required assignment of a device the backend reports read-only
  echo "##### required block assignment of a device its backend reports read-only (QubesDB mode=r)"
  quiet qvm-shutdown --wait $F
  quiet qvm-block unassign $F $B:loop1
  blk_setup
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
  inq $B 'blockdev --setrw /dev/loop1'
}
qubesd_restart() {
  echo "suspended dm devices before: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
  local n=0; while qvm-ls --raw-data --fields name,state | grep -q Transient && [ $n -lt 30 ]; do sleep 2; n=$((n+1)); done
  echo "qubes in Transient state: [$(qvm-ls --raw-data --fields name,state | grep -c Transient)]"
  r systemctl restart qubesd
  sleep 3; r systemctl is-active qubesd
  echo "suspended dm devices after: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
}
swaplog() { echo "$(date -u +%FT%TZ) EXP-U2-sub $* (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log; }
mkdir -p $D/logs
PATCHED=$D/qubes-core-dom0-4.3.53-1.u2sro.fc41.noarch.rpm
STOCK=/root/e2e/exp-u2-ver/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
test -f $PATCHED && test -f $STOCK || { echo "rpm missing"; exit 1; }
[ "$(rpm -q qubes-core-dom0)" = "qubes-core-dom0-4.3.53-1.fc41.noarch" ] || { echo "unexpected installed core-dom0"; exit 1; }
rpm -V qubes-core-dom0 > $D/logs/rpmV-baseline.txt 2>&1
mkqubes > $D/logs/mkqubes.log 2>&1
{ hdr; f03a; } > $D/logs/ro-before-stock.log 2>&1
swaplog "START swap qubes-core-dom0 -> 4.3.53-1.u2sro (block.xml read-only change only), qubesd restart"
{ hdr; rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}\n' $PATCHED $STOCK 2>/dev/null; sha256sum $PATCHED $STOCK
  r rpm -Uvh --oldpackage --replacepkgs $PATCHED; qubesd_restart; hdr
  echo "\$ grep -n readonly -B1 /usr/share/qubes/templates/libvirt/devices/block.xml"; grep -n readonly -B1 /usr/share/qubes/templates/libvirt/devices/block.xml
} > $D/logs/swap-in.log 2>&1
{ hdr; f03a; } > $D/logs/ro-after-patched.log 2>&1
{ hdr; f03reg; } > $D/logs/ro-regression-patched.log 2>&1
{ r rpm -Uvh --oldpackage --replacepkgs $STOCK; qubesd_restart; hdr
  rpm -V qubes-core-dom0 > $D/logs/rpmV-after.txt 2>&1
  echo "\$ rpm -V qubes-core-dom0   (baseline before the swap: [$(tr '\n' ' ' < $D/logs/rpmV-baseline.txt)])"; cat $D/logs/rpmV-after.txt
  if [ -z "$(grep -vxFf $D/logs/rpmV-baseline.txt $D/logs/rpmV-after.txt)" ]; then echo "rpm -V after the restore shows nothing that was not already in the pre-swap baseline"; else echo "WARNING: new rpm -V differences"; fi
} > $D/logs/swap-out.log 2>&1
swaplog "END restored $(rpm -q qubes-core-dom0), rpm -V: [$(tr '\n' ' ' < $D/logs/rpmV-after.txt)], qubesd $(systemctl is-active qubesd)"
quiet qvm-shutdown --wait $F $G $B
for q in $F $G $B; do qvm-remove -f $q >> $D/logs/cleanup.log 2>&1; done
echo "remaining e2e-u2s qubes: [$(qvm-ls --raw-list | grep -c e2e-u2s)]" >> $D/logs/cleanup.log
echo RUN-DONE
