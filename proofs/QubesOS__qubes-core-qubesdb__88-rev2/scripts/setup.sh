#!/bin/bash
# Run in the bare-metal host's dom0 as root: bash setup.sh (takes /root/e2e/LOCK around the dom0 package swaps)
# Makes two template clones with the base / PR qube packages and starts one AppVM on each
# while the matching dom0 package is installed (swap-start.sh restores the stock RPMs).
set -euo pipefail
E=/root/e2e/RV3QDB
R=/root/e2e/L3/rpms
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-qubesdb START: throwaway qubes e2e-rv3qdb-*; qubes-db dom0 RPMs (base build of main ec6e8299 and PR #88 revision c2578e46) installed only while each qube starts, then the stock 4.3.3 RPMs are reinstalled and checked with rpm -V (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
mk() {
  t=$1 sub=$2
  qvm-check -q "$t" 2>/dev/null && qvm-remove -f "$t"
  qvm-clone -q fedora-44-xfce "$t"
  qvm-tags "$t" add e2e-rv3qdb >/dev/null
  qvm-start -q "$t"
  tar c -C "$R/$sub/rpms" . | qvm-run -q -u root --pass-io "$t" 'rm -rf /root/r; mkdir -p /root/r; tar x -C /root/r'
  qvm-run -q -u root --pass-io "$t" 'cd /root/r && rm -f *devel* && sha256sum *.rpm && rpm -Uvh --oldpackage *.rpm 2>&1 | tail -n 3; rpm -qa | grep qubes-db | sort'
  qvm-shutdown --wait "$t"
}
mk e2e-rv3qdb-tbase qdb-base-f44
mk e2e-rv3qdb-tpr qdb-rv3pr88b-f44
for p in "q0 tbase" "q88 tpr"; do
  set -- $p
  qvm-check -q e2e-rv3qdb-$1 2>/dev/null && qvm-remove -f e2e-rv3qdb-$1
  qvm-create -q --class AppVM --template e2e-rv3qdb-$2 --label red e2e-rv3qdb-$1
  qvm-tags e2e-rv3qdb-$1 add e2e-rv3qdb >/dev/null
done
flock /root/e2e/LOCK bash /root/e2e/L3/swap-start.sh qubesdb qdb-base-f41 e2e-rv3qdb-q0
flock /root/e2e/LOCK bash /root/e2e/L3/swap-start.sh qubesdb qdb-rv3pr88b-f41 e2e-rv3qdb-q88
for b in qdb-base-f41 qdb-rv3pr88b-f41; do
  echo "reference $b qubesdb-daemon $(rpm2cpio $R/$b/rpms/qubes-db-4*.rpm | cpio -i --quiet --to-stdout ./usr/bin/qubesdb-daemon | sha256sum | cut -c1-64)"
done
