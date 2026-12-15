#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U14-ver; cd $W
R="nice -n 10 podman run --rm -v $W:/w:Z localhost/exp-u14-ver:41"
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
$R /w/unit.sh qubes-desktop-linux-manager v4.3.26 /root/cac-r43 qubes_config/tests qui/tests > logs/unit-dlm-v4.3.26-stock.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager u14ver/r43 /root/cac-r43 qubes_config/tests qui/tests > logs/unit-dlm-v4.3.26-fix.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager origin/main /root/cac-main qubes_config/tests qui/tests > logs/unit-dlm-main-stock.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager u14ver/main /root/cac-main qubes_config/tests qui/tests > logs/unit-dlm-main-fix.log 2>&1
$R /w/unit.sh qubes-manager v4.3.25-1 /root/cac-r43 qubesmanager/tests/test_vm_settings.py > logs/unit-qm-v4.3.25-stock.log 2>&1
$R /w/unit.sh qubes-manager u14ver/r43 /root/cac-r43 qubesmanager/tests/test_vm_settings.py > logs/unit-qm-v4.3.25-fix.log 2>&1
$R /w/unit.sh qubes-manager origin/main /root/cac-main qubesmanager/tests/test_vm_settings.py > logs/unit-qm-main-stock.log 2>&1
$R /w/unit.sh qubes-manager u14ver/main /root/cac-main qubesmanager/tests/test_vm_settings.py > logs/unit-qm-main-fix.log 2>&1
grep -H "passed\|failed\|error\|UNIT_EXIT" logs/unit-*.log | tail -30
echo "UNIT_ALL_DONE $(date -u +%FT%TZ)"
