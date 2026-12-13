#!/bin/bash
# qubes-issues#10926 scenario (lane IF1). Throwaway templates e2e-if1-t1/t2, never started.
echo "### host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) (nested Qubes OS 4.3.2 lab if1 on lab host, KSM on at L0)"
rpm -q qubes-core-admin-client python3-qubesadmin
for t in e2e-if1-t1 e2e-if1-t2; do qvm-check -q $t 2>/dev/null || qvm-create --class TemplateVM --label black $t; done
echo '$ qubes-prefs default_template e2e-if1-t2'
qubes-prefs default_template e2e-if1-t2
echo '$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2'
qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
echo '$ qvm-remove e2e-if1-t1 e2e-if1-t2      # answering y'
echo y | qvm-remove e2e-if1-t1 e2e-if1-t2
echo "[exit status $?]"
echo '$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2'
qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
echo "[exit status $?]"
echo '$ python3 -c '"'"'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'"'"
python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'
echo "[exit status $?]"
echo '# same crash when the second template is in use by a qube instead of a global property'
for t in e2e-if1-t3 e2e-if1-t4; do qvm-check -q $t 2>/dev/null || qvm-create --class TemplateVM --label black $t; done
qvm-check -q e2e-if1-app 2>/dev/null || qvm-create --class AppVM --template e2e-if1-t4 --label red e2e-if1-app
echo '$ qvm-remove -f e2e-if1-t3 e2e-if1-t4'
qvm-remove -f e2e-if1-t3 e2e-if1-t4
echo "[exit status $?]"
