#!/bin/bash
set -u
L=r712-run
D=/root/e2e/$L
cd "$D" || exit 1
mkdir -p logs
rm -f logs/run.done
echo "$(date -u +%FT%TZ) $L START: live arms on fresh clones of arch-published (qubes arch-*), no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
(
    bash stage/arm.sh revision arch-revision "$D/stage/pkgs-r712-6" plain app normal > logs/arm-revision.log 2>&1
    bash stage/arm.sh revision-hand arch-revision-hand "$D/stage/pkgs-r712-6" hand > logs/arm-revision-hand.log 2>&1
) &
(
    bash stage/arm.sh control arch-control "$D/stage/pkgs-ctl1" plain > logs/arm-control.log 2>&1
    bash stage/arm.sh posted-head-gpgdir-copy arch-posted-gpgdir-copy "$D/stage/pkgs-old5" copy > logs/arm-posted-head-gpgdir-copy.log 2>&1
    bash stage/arm.sh revision-gpgdir-copy arch-revision-gpgdir-copy "$D/stage/pkgs-r712-6" copy > logs/arm-revision-gpgdir-copy.log 2>&1
    bash stage/arm.sh posted-head-gpgdir-files arch-posted-gpgdir-files "$D/stage/pkgs-old5" files > logs/arm-posted-head-gpgdir-files.log 2>&1
    bash stage/arm.sh revision-gpgdir-files arch-revision-gpgdir-files "$D/stage/pkgs-r712-6" files > logs/arm-revision-gpgdir-files.log 2>&1
) &
wait
echo "RUN_DONE $(date -u +%FT%TZ)" > logs/run.done
