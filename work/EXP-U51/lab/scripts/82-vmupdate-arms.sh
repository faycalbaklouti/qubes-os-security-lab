#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/82-vmupdate-arms.log 2>&1
echo "=== EXP-U51 82-vmupdate-arms $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
while [ ! -f /root/completion-20261212/EXP-U51/logs/80-vmupdate.done ]; do sleep 15; done; echo "(queued: started after 80-vmupdate finished, $(date -u +%T))"
set -u
T=fedora-44-xfce
SKIP=whonix-gateway-18,whonix-workstation-18,debian-13-xfce
SVC="sys-net sys-firewall sys-usb"
svc() { for q in $SVC; do printf '%-13s domid=%-4s state=%-8s root is_outdated=%-5s tzdata in the qube: %s\n' $q "$(xl domid $q 2>/dev/null)" "$(qvm-ls --raw-data -O state $q)" "$(qvm-volume info $q:root is_outdated 2>/dev/null)" "$(timeout 600 qvm-run -p --no-gui $q 'rpm -q tzdata' 2>/dev/null)"; done; }
restart_svc() {
  for q in $(qvm-ls --raw-data -O name,state | awk -F'|' '/^e2e-exp-u51-/ && $2=="Running" {print $1}'); do qvm-shutdown --wait $q >/dev/null 2>&1; done
  qvm-shutdown --wait sys-firewall sys-usb >/dev/null 2>&1; qvm-shutdown --wait sys-net >/dev/null 2>&1
  qvm-start sys-net >/dev/null 2>&1; qvm-start sys-firewall >/dev/null 2>&1; qvm-start sys-usb >/dev/null 2>&1
}
prepare() {
  echo "--- prepare: pending tzdata update in $T, then service qubes restarted on that root"
  timeout 1800 qvm-run -p --no-gui -u root $T 'dnf -q -y downgrade tzdata >/dev/null 2>&1; rpm -q tzdata; dnf -q check-update tzdata | grep tzdata' 2>&1
  qvm-shutdown --wait $T; restart_svc
  for i in $(seq 1 120); do [ "$(qvm-features $T updates-available 2>/dev/null)" = 1 ] && break; sleep 5; done
  echo "$T updates-available=$(qvm-features $T updates-available) last-updates-check=$(qvm-features $T last-updates-check)"
  svc
}
arm() {
  echo "##### $1"; prepare
  echo "+ $2"; T0=$(date +%s); $2 > /root/u51-vmu.out 2>&1; rc=$?; tail -6 /root/u51-vmu.out; echo "rc=$rc after $(( $(date +%s) - T0 ))s"
  echo "--- after: template $(timeout 1800 qvm-run -p --no-gui $T 'rpm -q tzdata' 2>/dev/null)"; qvm-shutdown --wait $T
  svc
}
echo "### the 'page as written' arm before the patch is ARM 1 of 80-vmupdate.log (same command; service qubes kept their boot-time domain IDs 1, 3, 5)"
arm "ARM 2: patched page" "qubes-vm-update -T --restart --skip $SKIP"
arm "ARM 3: page as written (patch reverted)" "qubes-vm-update -T --skip $SKIP"
rm -f /root/u51-vmu.out
echo "### leave the lab with service qubes on the updated root"; restart_svc; svc

echo "=== END 82-vmupdate-arms $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/82-vmupdate-arms.done
