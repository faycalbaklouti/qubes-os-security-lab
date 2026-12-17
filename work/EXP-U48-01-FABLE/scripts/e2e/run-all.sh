#!/bin/bash
# dom0 driver: throwaway UpdateVM, stand-in content, harness runs, locked installed-files runs, then full cleanup.
set -uo pipefail
B=/root/e2e/u48f
VM=e2e-u48f-upd
LOG=$B/logs
mkdir -p "$LOG"
swaplog() { echo "$(date -u +%FT%TZ) EXP-U48-01-FABLE $*" >> /root/e2e/SWAP.log; }
cleanup() {
  qvm-shutdown --wait --timeout 120 "$VM" > /dev/null 2>&1 || qvm-kill "$VM" > /dev/null 2>&1 || true
  qvm-remove -f "$VM" > /dev/null 2>&1 || true
  echo "throwaway qubes left: $(qvm-ls --raw-list | grep -c '^e2e-u48f-' || true)"
  swaplog "END: throwaway qube $VM removed ($(qvm-ls --raw-list | grep -c '^e2e-u48f-' || true) left), no dom0 package changed outside the locked swap (boot_id $(cat /proc/sys/kernel/random/boot_id))"
}
trap cleanup EXIT

{
  echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
  rpm -q qubes-release fwupd fwupd-qubes-dom0 libjcat openssl python3 xen 2>&1
  uname -r
} > "$LOG/00-environment.txt"
swaplog "START: throwaway qube $VM (fedora-44-xfce, no netvm) for fwupd contrib/qubes metadata-signature runs; installed-files runs take LOCK separately (boot_id $(cat /proc/sys/kernel/random/boot_id))"

bash "$B/bundle/e2e/dom0-build.sh" > "$LOG/01-build.txt" 2>&1 || { echo "build failed"; cat "$LOG/01-build.txt"; exit 1; }

qvm-create --class AppVM --template fedora-44-xfce --label red "$VM" > /dev/null
qvm-prefs "$VM" netvm ''
qvm-prefs "$VM" maxmem 2000
qvm-start "$VM" > /dev/null
qvm-run -q -p -u root "$VM" 'mkdir -p /srv/standin /srv/arms' < /dev/null
qvm-run -q -p -u root "$VM" 'tar -x -C /srv/standin' < "$B/art/standin.tar"
tar -C "$B/bundle/arms" -cf - . | qvm-run -q -p -u root "$VM" 'tar -x -C /srv/arms'
qvm-run -q -p -u root "$VM" 'cat > /srv/vm-case.sh' < "$B/bundle/e2e/vm-case.sh"
{
  echo "updatevm $VM: $(qvm-prefs "$VM" template), netvm=[$(qvm-prefs "$VM" netvm)]"
  qvm-run -q -p "$VM" 'rpm -q libjcat fwupd curl python3; jcat-tool --version 2>&1 | head -1' < /dev/null
} > "$LOG/02-updatevm.txt" 2>&1

: > "$LOG/03-harness.txt"
harness() {
  local arm=$1 case=$2 pki=${3:-}
  qvm-run -q -p -u root "$VM" "bash /srv/vm-case.sh $case $arm" < /dev/null >> "$LOG/03-harness.txt" 2>&1
  PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 "$B/bundle/e2e/harness.py" "$arm" "$case" "$B/bundle/arms/$arm/src" \
    "$B/scratch/$arm-$case" "$VM" $pki < /dev/null 2>&1 | sed -e 's/\x1b\[[0-9;]*m//g' > "$B/h.out"
  grep -v -E '^\s*% Total|^\s*Dload|^\s*[0-9]+ +[0-9.]+[kMG]? ' "$B/h.out" >> "$LOG/03-harness.txt"
  echo >> "$LOG/03-harness.txt"
}
harness v2110 F1 real-pki
harness main F1 real-pki
harness patched F1 real-pki
harness reverted F1 real-pki
harness main G
harness patched G
harness reverted G
rm -rf "$B/scratch"

flock /root/e2e/LOCK bash "$B/bundle/e2e/installed.sh" > "$LOG/04-installed.txt" 2>&1
echo "installed phase exit=$?" >> "$LOG/04-installed.txt"
echo RUN_ALL_DONE
