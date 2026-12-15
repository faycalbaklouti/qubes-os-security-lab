#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/83-vmupdate-restart.log 2>&1
echo "=== EXP-U51 83-vmupdate-restart $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
T=fedora-44-xfce
SKIP=whonix-gateway-18,whonix-workstation-18,debian-13-xfce
SVC="sys-net sys-firewall sys-usb"
ids() { for q in $SVC; do printf '%s=%s ' $q "$(xl domid $q 2>/dev/null || echo -)"; done; echo; }
svc() { for q in $SVC; do printf '%-13s domid=%-4s state=%-8s root is_outdated=%s\n' $q "$(xl domid $q 2>/dev/null)" "$(qvm-ls --raw-data -O state $q)" "$(qvm-volume info $q:root is_outdated 2>/dev/null)"; done; }
stop_tpl() { qvm-shutdown --wait --timeout 300 $T >/dev/null 2>&1 || { echo "(template did not stop in 300 s; killed)"; qvm-kill $T >/dev/null 2>&1; sleep 10; }; }
pending() {
  echo "--- make an update pending in $T (downgrade tzdata), then shut the template down"
  timeout 1500 qvm-run -p --no-gui -u root $T 'dnf -q -y downgrade tzdata >/dev/null 2>&1; rpm -q tzdata; dnf -q check-update tzdata | grep tzdata' 2>&1
  stop_tpl
  for i in $(seq 1 60); do [ "$(qvm-features $T updates-available 2>/dev/null)" = 1 ] && break; sleep 5; done
  echo "$T updates-available=$(qvm-features $T updates-available) last-update=$(qvm-features $T last-update)"
}
arm() {
  echo "##### $1"; pending
  echo "before: $(ids)"; svc
  echo "+ $2"; T0=$(date +%s); timeout 2400 $2 > /root/test-vmu.out 2>&1; rc=$?
  grep -v -E '^\s*$' /root/test-vmu.out | tail -12; echo "rc=$rc after $(( $(date +%s) - T0 ))s"
  echo "after:  $(ids)"; svc
  echo "template: $(timeout 900 qvm-run -p --no-gui $T 'rpm -q tzdata' 2>&1) last-update=$(qvm-features $T last-update)"; stop_tpl
}
echo "### the hung run (ARM 3 of 80-vmupdate, stuck over an hour under host load) was stopped; template state:"
qvm-ls --raw-data -O name,state $T; stop_tpl
echo "### which qubes count as derived from $T (what --restart can reach)"
python3 -c "import qubesadmin; a=qubesadmin.Qubes(); print(sorted(v.name for v in a.domains['$T'].derived_vms))"
arm "ARM P: patched page: qubes-vm-update -T --restart" "qubes-vm-update -T --restart --no-progress --skip $SKIP"
arm "ARM R: page as written (patch reverted): qubes-vm-update -T" "qubes-vm-update -T --no-progress --skip $SKIP"
rm -f /root/test-vmu.out

echo "=== END 83-vmupdate-restart $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/83-vmupdate-restart.done
