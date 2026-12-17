#!/bin/bash
set -uo pipefail
D=/root/xenver2
WQ=untrusted
ts() { date -u +%H:%M:%S.%3NZ; }
qrun() { timeout 120 qvm-run --pass-io "$@" </dev/null; }
events_since() { qrun -u user "$WQ" "awk -v t='$1' '\$1 >= t && / EVENT /' /home/user/xs.log"; }

echo "=== R4.4 FINDING-02 live run, start $(date -u +%FT%TZ)"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
head -2 /etc/qubes-lab-image 2>/dev/null
echo "--- packages"
rpm -q xen-hypervisor xen-runtime xen-libs qubes-core-dom0 qubes-libvchan-xen
rpm -qi xen-runtime | grep -E '^(Version|Release|Build Date|Build Host|Signature|Source RPM|Install Date)'
rpm -qi xen-hypervisor | grep -E '^(Version|Release|Build Date|Signature|Source RPM)'
echo "--- hypervisor"
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_changeset|xen_commandline|cc_compile_date)'
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
echo "--- xenstored"
pid=$(pidof xenstored)
echo "xenstored pid=$pid exe=$(readlink /proc/$pid/exe) cmdline=$(tr '\0' ' ' < /proc/$pid/cmdline)"
ls /usr/sbin/oxenstored 2>/dev/null || echo "no oxenstored installed"
rpm -qf /usr/sbin/xenstored
rpm -V xen-runtime | grep -E 'xenstored' || echo "rpm -V xen-runtime: no change to xenstored files"
sha256sum /usr/sbin/xenstored
python3 $D/xs_dom0.py get-perms @releaseDomain
python3 $D/xs_dom0.py get-perms @introduceDomain

echo "=== test qubes"
for q in untrusted vault work; do qvm-prefs "$q" netvm ""; qvm-prefs "$q" memory 400; qvm-prefs "$q" maxmem 400; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM untrusted vault work
echo "default_dispvm=$(qubes-prefs default_dispvm)"

echo "=== start the watcher qube and the watcher (normal user, not told any other domid)"
timeout 300 qvm-start "$WQ"
W=$(xl domid "$WQ")
qrun -u user "$WQ" 'id; ls -l /dev/xen/xenbus; uname -r'
timeout 120 qvm-run --pass-io -u user "$WQ" 'cat > /home/user/xs_release_watch.py' < $D/xs_release_watch.py
qrun -u user "$WQ" 'sha256sum /home/user/xs_release_watch.py'
FIRST=$(( W > 10 ? W - 10 : 1 )); LAST=$(( W + 50 ))
qrun -u user "$WQ" "setsid nohup python3 /home/user/xs_release_watch.py /home/user/xs.log 900 $FIRST $LAST </dev/null >/dev/null 2>&1 & echo started"
for i in $(seq 1 40); do qrun -u user "$WQ" 'grep -q READY /home/user/xs.log 2>/dev/null' && break; sleep 1; done
qrun -u user "$WQ" 'cat /home/user/xs.log'
echo "watcher domid=$W, watch window $FIRST-$LAST"

echo "=== phase A (stock R4.4): start vault, then shut it down"
timeout 300 qvm-start vault
VA=$(xl domid vault); echo "vault domid=$VA"
sleep 3
tA=$(ts); echo "phase A shutdown starts $tA"
timeout 300 qvm-shutdown --wait vault; echo "vault halted $(ts)"
sleep 3
events_since "$tA"

echo "=== phase B (stock R4.4): start and stop work, then one disposable call"
timeout 300 qvm-start work
WB=$(xl domid work); echo "work domid=$WB"
sleep 3
tB=$(ts); echo "phase B shutdown starts $tB"
timeout 300 qvm-shutdown --wait work; echo "work halted $(ts)"
sleep 3
events_since "$tB"
tB2=$(ts); echo "disposable call starts $tB2"
timeout 300 qvm-run --dispvm="$(qubes-prefs default_dispvm)" --pass-io 'echo "disposable ran in $(hostname)"' </dev/null || echo "disposable call failed rc=$?"
echo "disposable call done $(ts)"
sleep 8
xl list
events_since "$tB2"

echo "=== phase C (R4.3 permission restored by hand, stand-in fix): dom0 sets @releaseDomain to n0"
tC=$(ts)
python3 $D/xs_dom0.py set-perms @releaseDomain n0
python3 $D/xs_dom0.py get-perms @releaseDomain
sleep 2
qrun -u user "$WQ" "grep -E 'GET_PERMS' /home/user/xs.log | head -2"
events_since "$tC"

echo "=== phase D (after): start vault, check qrexec in both qubes, shut vault down"
timeout 300 qvm-start vault
VD=$(xl domid vault); echo "vault domid=$VD (inside the watch window: $([ $VD -ge $FIRST ] && [ $VD -le $LAST ] && echo yes || echo no))"
echo "qrexec into vault: $(qrun vault 'id -un; uname -r' | tr '\n' ' ')"
echo "qrexec into untrusted: $(qrun -u user untrusted 'echo watcher-qube-ok')"
tD=$(ts); echo "phase D shutdown starts $tD"
timeout 300 qvm-shutdown --wait vault; echo "vault halted $(ts)"
qvm-ls --raw-data --fields NAME,STATE vault
sleep 3
echo "events after phase D shutdown start (expect none):"
events_since "$tD"
echo "--- stop the watcher and print its whole log"
qrun -u user "$WQ" 'touch /tmp/xs_release_watch.stop'
sleep 2
qrun -u user "$WQ" 'cat /home/user/xs.log'
echo "PHASES tA=$tA tB=$tB tB2=$tB2 tC=$tC tD=$tD W=$W VA=$VA WB=$WB VD=$VD"
timeout 300 qvm-shutdown --wait "$WQ"
xl list
echo "=== R4.4 FINDING-02 live run, end $(date -u +%FT%TZ)"
