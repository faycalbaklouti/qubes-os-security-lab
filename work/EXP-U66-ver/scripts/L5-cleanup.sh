#!/bin/bash
set -u
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
L=/root/completion-20261212/exp-u66-ver

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u

say "remove the throwaway qubes"
for v in e2e-exp-u66-ver-net e2e-exp-u66-ver-b e2e-exp-u66-ver-fw; do
  qvm-check "$v" >/dev/null 2>&1 || continue
  qvm-check --running "$v" >/dev/null 2>&1 && run qvm-kill "$v"
  run qvm-remove -f "$v"
done
run rm -f /etc/qubes/policy.d/29-e2e-exp-u66-ver.policy

say "remove the template under /root/e2e/LOCK"
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK not taken"; exit 1; }
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver NOTE the END line at 05:31:29Z above came from an install attempt that failed signature verification (no --keyring); nothing was installed then" >> /root/e2e/SWAP.log
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver START remove template openbsd-8 and the lane's qubes" >> /root/e2e/SWAP.log
qvm-check --running openbsd-8 >/dev/null 2>&1 && run qvm-kill openbsd-8
run qvm-template --yes remove openbsd-8
qvm-check openbsd-8 >/dev/null 2>&1 && run qvm-remove -f openbsd-8
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver END template openbsd-8 and e2e-exp-u66-ver-* removed; /etc/qubes/repo-templates untouched; no dom0 package change" >> /root/e2e/SWAP.log
flock -u 9; exec 9>&-

say "lane files in dom0"
run rm -rf "$L"

say "checks"
echo "\$ qvm-ls | grep -E 'openbsd|u66'"; qvm-ls --raw-list | grep -E "openbsd|u66"; echo "[end]"
echo "\$ lvs | grep -E 'openbsd|u66'"; lvs --noheadings -o lv_name 2>/dev/null | grep -E "openbsd|u66"; echo "[end]"
echo "\$ losetup -a | grep -c openbsd"; losetup -a | grep -c openbsd
run ls /etc/qubes/policy.d
run ls /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
run ls -la /root/.gnupg
run ls -la "$L"
echo "\$ tail -4 /root/e2e/SWAP.log"; tail -4 /root/e2e/SWAP.log
run xl info free_memory
echo "L5-DONE"
