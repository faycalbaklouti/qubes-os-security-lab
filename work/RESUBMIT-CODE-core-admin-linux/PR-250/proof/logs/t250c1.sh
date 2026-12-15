#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: live run for the first commit of QubesOS/qubes-core-admin-linux#250
# (5c47d3b, tree 997702d4) on bare-metal Qubes OS 4.3.2. Arms: main 2532b67 (calmain), the commit (cal250c1),
# main again (calmain-again, the reverted arm). The vmupdate package comes from RPMs built from each tree and is
# loaded with PYTHONPATH, with core-admin-client main's qubesadmin (2532b67 imports qubesadmin.utils.shutdown and
# start, which python3-qubesadmin 4.3.x lacks). Two throwaway templates stand in for templates whose update agent
# prints odd or normal progress values (test_sitecustomize.py). Adapted from t250r.sh of the earlier run.
set -u
D=/var/tmp/rcal250
QA=$D/qubesadmin-main
ODD=test-upd-odd
NORMAL=test-upd-normal
L=$D/logs-c1
mkdir -p $L
ARMS="calmain cal250c1 calmain-again"
ts() { date -u +%FT%TZ; }
VU() {
    PYTHONPATH=$D/vmupd-$1/usr/lib/python3.13/site-packages:$QA timeout 300 python3 -c \
        "import sys; sys.argv[0]='qubes-vm-update'; from vmupdate.vmupdate import main; sys.exit(main())" "${@:2}"
}
state() { for q in $ODD $NORMAL; do echo "   when qubes-vm-update returned: $q $(qvm-ls --raw-data --fields STATE $q)"; done; }
waithalt() {
    local q t
    for q in $ODD $NORMAL; do
        if [ "$(qvm-ls --raw-data --fields STATE $q)" = Running ]; then
            echo "   $q left running: qvm-shutdown --wait $q"
            qvm-shutdown --wait $q
        fi
        for t in $(seq 120); do [ "$(qvm-ls --raw-data --fields STATE $q)" = Halted ] && break; sleep 1; done
        echo "   $q $(qvm-ls --raw-data --fields STATE $q) after waiting ${t} s"
    done
}
setodd() {
    qvm-start -q $ODD
    qvm-run -p -u root $ODD "cat > /etc/test-progress" < $D/$1
    echo "   $ODD /etc/test-progress: $(qvm-run -p -u root $ODD 'tr "\n" "|" < /etc/test-progress')"
    qvm-shutdown --wait $ODD
    waithalt
}
feed() {
    local out=$L/$1-$2.out
    echo "-- $1: qubes-vm-update --targets $ODD,$NORMAL --force-update --just-print-progress (what the updater GUI reads)"
    VU ${1%-again} --targets $ODD,$NORMAL --force-update --just-print-progress > $out 2>&1; echo "   exit code $?"
    echo "   $(wc -l < $out) lines:"; sed 's/^/     /' $out
    state; waithalt
}
bars() {
    local out=$L/$1-$2-bars.out
    echo "-- $1: terminal bars (qubes-vm-update --targets $ODD,$NORMAL --force-update, stdout and stderr captured)"
    VU ${1%-again} --targets $ODD,$NORMAL --force-update > $out 2>&1; echo "   exit code $?"
    echo "   $(wc -l < $out) lines; last lines and errors:"
    { tail -n 4 $out; grep -E "^[A-Za-z]*Error" $out | sort | uniq -c; } | sed 's/^/     /'
    state; waithalt
}

echo "== $(ts) qubes-core-admin-linux#250 first commit $(cat $D/HEAD-c1)"
echo "host: $(hostname) $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
echo "boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
rpm -q qubes-core-dom0-linux qubes-core-dom0 python3-qubesadmin qubes-desktop-linux-manager
for t in calmain cal250c1; do
    echo "$t vmupdate/qube_connection.py sha256 $(sha256sum $(find $D/vmupd-$t -path '*site-packages/vmupdate/qube_connection.py') | cut -c1-16), all vmupdate *.py (LC_ALL=C order) $(cd $D/vmupd-$t && find . -path '*site-packages/vmupdate*' -name '*.py' | LC_ALL=C sort | xargs cat | sha256sum | cut -c1-16)"
done
echo "qubesadmin on PYTHONPATH: QubesOS/qubes-core-admin-client $(cat $QA/COMMIT)"
printf 'nan\n250\n-3\n20.0\ninf\n40.0\n100.0\n<EOF>\n' > $D/progress.odd1
printf '20.0\n   \n40.0\n100.0\n<EOF>\n' > $D/progress.odd2
printf '25.0\n50.0\n75.0\n100.0\n<EOF>\n' > $D/progress.normal
qvm-start -q $NORMAL
qvm-run -p -u root $NORMAL "cat > /etc/test-progress" < $D/progress.normal
echo "   $NORMAL /etc/test-progress: $(qvm-run -p -u root $NORMAL 'tr "\n" "|" < /etc/test-progress')"
qvm-shutdown --wait $NORMAL

echo; echo "######## odd values: nan, 250, -3, 20.0, inf, 40.0, 100.0"
setodd progress.odd1
for t in $ARMS; do feed $t odd1; bars $t odd1; done
echo; echo "######## a line of only spaces: 20.0, '   ', 40.0, 100.0"
setodd progress.odd2
for t in $ARMS; do feed $t odd2; done
echo; echo "######## regression: normal progress only (both templates print 25/50/75/100)"
setodd progress.normal
for t in $ARMS; do feed $t normal; done
echo; echo "######## the updater GUI's stderr handler (installed qubes-desktop-linux-manager) fed each arm's odd-values output"
for t in calmain cal250c1; do
    echo "-- $t"
    python3 $D/gui_handler_check.py < $L/$t-odd1.out 2>&1 | sed 's/^/     /'
done
echo "== done $(ts)"
