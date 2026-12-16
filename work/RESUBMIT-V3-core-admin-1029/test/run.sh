#!/bin/bash
# Runs the arms in dom0 under /root/e2e/LOCK and restores the official packages at the end.
#   before   official xen 4.19.6-7 and stubdom 4.3.4-1: repro, regress, stale (part 1)
#   fix      patched xen-libs and stubdom images: stale2 (takes over the running HVM), repro, regress, nonet
#   xenonly  patched xen-libs with the official stubdom image: repro (expected to cut the HVM off)
#   reverted official packages again: repro
set -u
. /root/test-run/RESUBMIT-V3-core-admin-1029/lib1029.sh
mkdir -p $D/logs /root/e2e
exec > >(tee -a $D/logs/chain.log) 2>&1
ARMS=${ARMS:-before stale fix xenonly reverted}; FINAL=${FINAL:-1}
restore() {
  rpm -q xen-libs | grep -q -E '\.fix|\.stock' && swap_xen $D/rpms/official-xen
  rpm -q xen-hvm-stubdom-linux | grep -q '\.fix' && swap_stubdom $D/rpms/official-stubdom
  echo "[restore] $(ts) $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ') rpm -V: $(rpm -V $XENPKGS $SDPKGS 2>&1 | grep -v '^$' | wc -l) lines"
}
on_exit() { echo "[exit] $(ts) restoring if needed"; restore; }
trap on_exit EXIT
exec 9>/root/e2e/LOCK
echo "waiting for LOCK $(date -u +%FT%TZ)"; flock -w 7200 9 || { echo "LOCK timeout"; exit 1; }
BOOT=$(cat /proc/sys/kernel/random/boot_id)
swaplog "START: xen-libs and stubdom image arms for the proper fix behind qubes-core-admin#1029 (official, patched, patched xen only, official again), holding LOCK; throwaway qubes e2e-r1029-*; virtxend and qubesd restarted at each xen package swap (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
arm_log() {
  local since; since=$(date '+%Y-%m-%d %H:%M:%S')
  "$@"
  echo "qubesd journal during this step: $(journalctl -u qubesd --since "$since" --no-pager -o cat | grep -c 'unhandled exception') unhandled exception lines"
  journalctl -u qubesd --since "$since" --no-pager -o cat | grep -E 'unhandled exception|^[A-Za-z.]*(Error|Exception): ' | sort | uniq -c | head -5
  echo "libxl driver log lines during this step:"; awk -v s="$(date -d "$since" -u +%Y-%m-%dT%H:%M)" '$0 >= s' /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null | grep -i -E "stubdom|vif|nic|error" | tail -20 | sed 's/^/    | /'
}
bash $D/r1029.sh setup x
if [[ " $ARMS " == *" before "* ]]; then
  echo "=== ARM before: $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ')"
  arm_log bash $D/r1029.sh repro before
  arm_log bash $D/r1029.sh regress before
fi
if [[ " $ARMS " == *" stale "* ]]; then
  echo "=== ARM stale (stock packages): $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ')"
  arm_log bash $D/r1029.sh stale before
fi
if [[ " $ARMS " == *" fix "* ]]; then
  swap_xen $D/rpms/fix-xen; swap_stubdom $D/rpms/fix-stubdom
  echo "=== ARM fix: $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ')"
  arm_log bash $D/r1029.sh stale2 fix
  arm_log bash $D/r1029.sh repro fix
  arm_log bash $D/r1029.sh regress fix
  arm_log bash $D/r1029.sh nonet fix
fi
if [[ " $ARMS " == *" xenonly "* ]]; then
  swap_stubdom $D/rpms/official-stubdom
  echo "=== ARM xenonly: $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ')"
  arm_log bash $D/r1029.sh repro xenonly
fi
if [[ " $ARMS " == *" reverted "* ]]; then
  swap_xen $D/rpms/official-xen; swap_stubdom $D/rpms/official-stubdom
  echo "=== ARM reverted: $(rpm -q xen-libs xen-hvm-stubdom-linux | tr '\n' ' ')"
  arm_log bash $D/r1029.sh repro reverted
fi
restore
if [ "$FINAL" = 1 ]; then
  bash $D/r1029.sh cleanup x
  rpm -q $XENPKGS $SDPKGS | tr '\n' ' '; echo
  swaplog "END: official xen 4.19.6-7 and stubdom 4.3.4-1 packages restored (rpm -V: $(rpm -V $XENPKGS $SDPKGS 2>&1 | grep -v '^$' | wc -l) lines), throwaway qubes e2e-r1029-* removed ($(qvm-ls --raw-list | grep -c '^e2e-r1029-') left), LOCK released (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
else
  swaplog "NOTE: arms '$ARMS' done with the official packages installed (rpm -V: $(rpm -V $XENPKGS $SDPKGS 2>&1 | grep -v '^$' | wc -l) lines); throwaway qubes e2e-r1029-* kept for the next arms (e2e-r1029-hvm stays running on netvm none with its stubdomain vif), LOCK released (boot_id $BOOT)"
fi
flock -u 9
echo "CHAIN-DONE $(ts)"
