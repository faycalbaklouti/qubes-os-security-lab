#!/bin/bash
. "$(dirname "$(readlink -f "$0")")/lib.sh"
P=$1
R=$L/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.pr50
MAIN=${R}main.fc41.noarch.rpm
FIX=${R}fix.fc41.noarch.rpm
REVERT=${R}revert.fc41.noarch.rpm
mkdir -p $L/logs
hdr
[ "$(cat /proc/sys/kernel/random/boot_id)" = "2b9452b8-8c8e-474c-81a2-e988c10e27da" ] || { echo "WRONG_HOST"; exit 1; }
case $P in
  setup)
    echo "$(date -u +%FT%TZ) $LANE START: throwaway qubes ${PFX}* and disp-mgmt-${PFX}*; each package swap is logged as a window below" >> /root/e2e/SWAP.log
    bash $L/env.sh > $L/logs/env.log 2>&1
    bash $L/setup.sh > $L/logs/setup.log 2>&1
    grep -h SCRIPT_DONE $L/logs/env.log $L/logs/setup.log ;;
  restore)
    bash $L/window.sh restore display restore ;;
  stock)
    bash $L/window.sh stock $STOCK arm:stock ;;
  main)
    bash $L/window.sh main-1 $MAIN arm:main running:main parallel:main
    bash $L/window.sh main-2 $MAIN prestart:main:configure prestart:main:policy startfail:main:unusable-template dies:main
    bash $L/window.sh main-3 $MAIN interrupt:main:while-the-DispVM-is-created interrupt:main:while-the-DispVM-starts interrupt:main:while-salt-runs ;;
  main1)
    bash $L/window.sh main-1 $MAIN arm:main running:main parallel:main ;;
  mainx)
    bash $L/window.sh main-8 $MAIN probe:main ;;
  main2)
    bash $L/window.sh main-4 $MAIN normal:main templates:main twice:main
    bash $L/window.sh main-5 $MAIN pair:main multi:main sigkill:main startfail:main:qrexec-timeout ;;
  fix)
    bash $L/window.sh fix-1 $FIX arm:fix running:fix normal:fix
    bash $L/window.sh fix-2 $FIX templates:fix twice:fix parallel:fix pair:fix multi:fix
    bash $L/window.sh fix-3 $FIX prestart:fix:configure prestart:fix:policy startfail:fix:unusable-template startfail:fix:no-memory startfail:fix:qrexec-timeout dies:fix sigkill:fix
    bash $L/window.sh fix-4 $FIX interrupt:fix:while-the-DispVM-is-created interrupt:fix:while-the-DispVM-starts interrupt:fix:while-salt-runs probe:fix ;;
  revert)
    bash $L/window.sh revert $REVERT arm:revert ;;
  removed)
    bash $L/window.sh fix-5 $FIX removed:fix ;;
  nomem)
    bash $L/window.sh main-6 $MAIN startfail:main:no-memory ;;
  cleanup)
    bash $L/cleanup.sh > $L/logs/cleanup.log 2>&1
    grep -h SCRIPT_DONE $L/logs/cleanup.log ;;
esac
echo "$(date -u +%FT%TZ) PHASE_DONE $P"
