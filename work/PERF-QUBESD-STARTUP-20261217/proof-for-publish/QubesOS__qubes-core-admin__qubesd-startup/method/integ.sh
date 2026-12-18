#!/bin/bash
# Integration tests that create qubes and hit the name checks of the collection, once per arm (dom0, as root):
# install the arm's package, stop qubesd, run the tests, start qubesd; the original package is restored at the end.
# usage: systemd-run --unit pqs-integ bash /root/pqs/integ.sh
set -u
D=/root/pqs
O=$D/results
ORIG=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
TESTS="qubes.tests.integ.basic/TC_00_Basic/test_000_qubes_create qubes.tests.integ.basic/TC_00_Basic/test_100_qvm_create qubes.tests.integ.basic/TC_01_Properties"
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
exec 9> "$D/session.lock"
flock -n 9 || { echo "another session holds $D/session.lock" > "$O/integ.log"; exit 1; }
exec > "$O/integ.log" 2>&1
echo "== integ start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for arm in stock:$D/rpms/qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch.rpm pr:$D/rpms/qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch.rpm; do
    name=${arm%%:*}
    rpm -Uvh --oldpackage --replacepkgs "${arm#*:}" > /dev/null 2>&1 || { echo "install failed for $name"; continue; }
    echo "== $name: $(rpm -q qubes-core-dom0)"
    systemctl stop qubesd
    (cd / && timeout 3600 python3 -m qubes.tests.run -v $TESTS > "$O/integ-$name.log" 2>&1; echo "integ exit=$?" >> "$O/integ-$name.log")
    systemctl start qubesd; wait_qubesd
    grep -E ' \.\.\. |^Ran |^OK|^FAILED|integ exit' "$O/integ-$name.log"
    echo "test qubes left: $(qvm-ls --raw-list | grep -c '^test-')"
done
rpm -Uvh --oldpackage --replacepkgs "$ORIG" > /dev/null 2>&1 || echo "RESTORE FAILED"
systemctl restart qubesd; wait_qubesd
echo "restored $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
echo "== integ end $(date -u +%FT%TZ)"
touch "$O/done-integ"
