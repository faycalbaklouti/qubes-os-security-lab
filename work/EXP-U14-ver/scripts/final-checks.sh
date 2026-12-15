#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U14-ver; cd $W
R="nice -n 10 podman run --rm -v $W:/w:Z localhost/exp-u14-ver:41"
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rm -f rpms/qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm
$R /w/rpm-build.sh qubes-desktop-linux-manager u14ver/r43 1.0.u14fix 2>&1 | grep "^building\|^'/tmp" 
sha256sum rpms/*u14fix*.rpm
podman run --rm -v $W:/w:Z -e PYTHONPATH=/root/cac-main:/root/qrexec:/tmp/src localhost/exp-u14-ver:41 /w/black2.sh > logs/black-pylint-dlm-main-fix.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager v4.3.26 /root/cac-r43 qubes_config/tests qui/tests > logs/unit-dlm-v4.3.26-stock.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager u14ver/r43 /root/cac-r43 qubes_config/tests qui/tests > logs/unit-dlm-v4.3.26-fix.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager origin/main /root/cac-main qubes_config/tests qui/tests > logs/unit-dlm-main-stock.log 2>&1
$R /w/unit.sh qubes-desktop-linux-manager u14ver/main /root/cac-main qubes_config/tests qui/tests > logs/unit-dlm-main-fix.log 2>&1
{ for spec in "qubes-desktop-linux-manager origin/main" "qubes-desktop-linux-manager u14ver/main" "qubes-manager origin/main" "qubes-manager u14ver/main"; do $R /w/lane-tests.sh $spec; echo; done; } > logs/lane-tests-on-main-stock-and-fix.log 2>&1
echo "FINAL_CHECKS_DONE $(date -u +%FT%TZ)"
