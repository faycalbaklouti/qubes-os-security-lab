set -u
SRC=${SRC:?source template}
T=e2e-exp-u51-tpl
S=e2e-exp-u51-svc
W=$(mktemp -d /tmp/e2e-exp-u51-XXXX)
echo "=== EXP-U51 84-vmupdate-isolated $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
rpm -q qubes-core-dom0-linux qubes-core-admin-client qubes-core-dom0
echo "### throwaway template clone of $SRC and a throwaway service qube based on it (only these two are targeted, nothing else is updated or restarted)"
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
  echo "+ $2"; T0=$(date +%s); timeout 2400 $2 > $W/out 2>&1; rc=$?; grep -v -E '^\s*$' $W/out | tail -8; echo "rc=$rc after $(( $(date +%s) - T0 ))s"
  echo "after:  $(ids)"
  echo "template: $(timeout 900 qvm-run -p --no-gui $T 'rpm -q tzdata' 2>&1)"; qvm-shutdown --wait --timeout 300 $T >/dev/null 2>&1 || qvm-kill $T >/dev/null 2>&1
}
arm "ARM 1: page as written (no --restart; --targets keeps the run to the throwaway template)" "qubes-vm-update --targets $T --no-progress"
arm "ARM 2: patched page: --restart" "qubes-vm-update --targets $T --restart --no-progress"
arm "ARM 3: page as written again (patch reverted)" "qubes-vm-update --targets $T --no-progress"
echo "### cleanup"; qvm-shutdown --wait --timeout 300 $S >/dev/null 2>&1 || qvm-kill $S >/dev/null 2>&1; qvm-remove -f $S 2>&1 | tail -1; qvm-remove -f $T 2>&1 | tail -1
qvm-ls --raw-data -O name | grep -c e2e-exp-u51 ; rm -rf $W
echo "=== END 84-vmupdate-isolated $(date -u +%FT%TZ)"
