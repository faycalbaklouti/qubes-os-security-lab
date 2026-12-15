set -u
SRC=${SRC:?source template}
T=e2e-exp-u51-tpl2
S=e2e-exp-u51-svc2
W=$(mktemp -d /tmp/e2e-exp-u51-XXXX)
echo "=== EXP-U51 87-vmupdate-restart-clean $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
rpm -q qubes-core-dom0-linux qubes-core-admin-client qubes-core-dom0
echo "### throwaway template clone of $SRC and a throwaway service qube based on it; --targets limits every run to the throwaway template"
echo "### (the page's -T would update every template of this shared lab and restart its sys-net/sys-firewall; -T and --targets only select targets, --restart is the same option)"
qvm-clone $SRC $T 2>&1 | tail -1
qvm-create -t $T -l red $S; qvm-prefs $S netvm ''; qvm-prefs $S memory 600; qvm-prefs $S maxmem 0; qvm-prefs $S qrexec_timeout 600
qvm-features $S servicevm 1; echo "$S servicevm=$(qvm-features $S servicevm) template=$(qvm-prefs $S template)"
timeout 900 qvm-start $S 2>&1 | tail -1
ids() { printf '%s domid=%s state=%s root is_outdated=%s\n' $S "$(xl domid $S 2>/dev/null || echo -)" "$(qvm-ls --raw-data -O state $S)" "$(qvm-volume info $S:root is_outdated 2>/dev/null)"; }
pending() {
  echo "--- make an update pending in $T (downgrade tzdata), then shut the template down"
  timeout 1500 qvm-run -p --no-gui -u root $T 'dnf -q -y downgrade tzdata >/dev/null 2>&1; rpm -q tzdata; dnf -q check-update tzdata | grep tzdata' 2>&1
  qvm-shutdown --wait --timeout 300 $T >/dev/null 2>&1 || qvm-kill $T >/dev/null 2>&1
  for i in $(seq 1 60); do [ "$(qvm-features $T updates-available 2>/dev/null)" = 1 ] && break; sleep 5; done
  echo "$T updates-available=$(qvm-features $T updates-available)"
}
arm() {
  echo "##### $1"; pending
  echo "before: $(ids)"
  echo "+ $2"; T0=$(date +%s); timeout 2400 $2 > $W/out 2>&1; rc=$?
  tr '\r' '\n' < $W/out | grep -v -E '^\s*$|[0-9]+%\|' | tail -n 8; echo "rc=$rc after $(( $(date +%s) - T0 ))s"
  echo "after:  $(ids)"
  echo "update log: $(grep -E 'tzdata .* -> ' /var/log/qubes/update-$T.log | tail -n 1 | cut -c1-120)"
}
arm "ARM B: page as written (no --restart)" "qubes-vm-update --targets $T"
arm "ARM P: patched page (--restart)" "qubes-vm-update --targets $T --restart"
arm "ARM R: patch reverted (no --restart again)" "qubes-vm-update --targets $T"
echo "### cleanup"; qvm-shutdown --wait --timeout 300 $S >/dev/null 2>&1 || qvm-kill $S >/dev/null 2>&1; qvm-remove -f $S 2>&1 | tail -1
qvm-shutdown --wait --timeout 300 $T >/dev/null 2>&1; qvm-remove -f $T 2>&1 | tail -1
echo "e2e-exp-u51 qubes left: $(qvm-ls --raw-data -O name | grep -c e2e-exp-u51)"; rm -rf $W
echo "=== END 87-vmupdate-restart-clean $(date -u +%FT%TZ)"
