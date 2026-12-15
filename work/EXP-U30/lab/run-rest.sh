#!/bin/bash
# EXP-U30: remaining lab tests, run one after another (none may overlap: T3 turns swap off, T4 swaps the stubdomain rootfs)
cd /root/completion-20261212/EXP-U30
bash t2/t2b-salt-firewall-clean.sh > t2/t2b.log 2>&1
bash t7/t7b-local-rpm.sh > t7/t7b.log 2>&1
bash t3/t3-ram-qube.sh > t3/t3.log 2>&1
bash t6/t6-waydroid-sysusb.sh > t6/t6.log 2>&1
bash t4/t4-stubdom.sh > t4/t4.log 2>&1
echo "## all done $(date -u +%FT%TZ)" > run-rest.done
