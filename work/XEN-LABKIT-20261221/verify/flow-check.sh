#!/bin/bash
# flow-check.sh - the README's Quick start with a custom XTF test, then dmesg after a dom0 crash.
set -u
run() {
	echo "\$ $*"
	"$@" 2>&1
	echo "[exit $?]"
	echo
}
R=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-20261221
W=$R/verify/flow-src
N=XEN-LABKIT-flow
rm -rf "$W"
mkdir -p "$W"
cp -a /srv/qubes-lab/xenlab/src/xtf/tests/example "$W/kitcheck"
sed -i -E 's/^(NAME[[:space:]]*:=[[:space:]]*)example$/\1kitcheck/' "$W/kitcheck/Makefile"
cd "$W" || exit 1
run grep -n '^NAME' kitcheck/Makefile

echo "### Quick start with a custom test"
run xenlab start "$N" xen43 debug
run xenlab copy "$N" ./kitcheck /opt/xtf/tests/kitcheck
echo "\$ xenlab ssh $N make -C /opt/xtf -j4"
out=$(xenlab ssh "$N" make -C /opt/xtf -j4 < /dev/null 2>&1)
echo "[exit $?; $(grep -c . <<< "$out") lines; the kitcheck ones:]"
grep -E "kitcheck" <<< "$out" | grep -vE "^(gcc|ld|python3?|objcopy) " | head -6
echo
run xenlab xtf "$N" test-hvm64-kitcheck
run xenlab xtf "$N" test-pv64-kitcheck
run du -h "/srv/qubes-lab/xenlab/run/$N/disk.qcow2"

echo "### xtf and dmesg inside a script read from stdin"
bash -s <<EOF2
xenlab xtf $N test-pv64-example | tail -n 1
xenlab dmesg $N | tail -n 1
echo STDIN-INTACT
EOF2
echo

echo "### dom0 crash, then xenlab dmesg"
echo "\$ timeout 15 xenlab ssh $N 'echo c > /proc/sysrq-trigger'"
timeout 15 xenlab ssh "$N" 'echo c > /proc/sysrq-trigger' < /dev/null 2>&1
echo "[exit $?]"
echo
sleep 5
t0=$SECONDS
echo "\$ timeout 120 xenlab dmesg $N | tail -n 8"
timeout 120 xenlab dmesg "$N" < /dev/null 2>&1 | tr -d '\r' | tail -n 8
echo "[exit ${PIPESTATUS[0]}; $((SECONDS - t0)) s]"
echo
run xenlab list
run xenlab stop "$N"
rm -rf "$W"
