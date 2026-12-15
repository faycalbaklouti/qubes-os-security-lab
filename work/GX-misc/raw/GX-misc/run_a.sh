#!/bin/bash
# dom0 driver for patch (a): x86/xen alloc_discontig_frames.
# usage: run_a.sh <kernel-dir-name> <label stock|patched> <race-boots>
# Needs /root/e2e/GX-misc/discontig_race-<label>.ko
set -u
K=$1 L=$2 N=$3
VM=e2e-gx-pv
D=/root/e2e/GX-misc/a-$L
mkdir -p "$D"
exec > >(tee -a "$D/run.log") 2>&1
echo "== $(date -u +%FT%TZ) kernel=$K label=$L boots=$N"

if ! qvm-check -q "$VM" 2>/dev/null; then
	qvm-create --class AppVM --template fedora-44-xfce --label red "$VM"
fi
qvm-shutdown --wait --timeout 60 "$VM" 2>/dev/null
qvm-prefs "$VM" virt_mode pv
qvm-prefs "$VM" vcpus 2
qvm-prefs "$VM" memory 1000
qvm-prefs "$VM" maxmem 0
qvm-prefs "$VM" netvm ''
qvm-prefs "$VM" kernel "$K"
qvm-prefs "$VM" kernelopts ''
qvm-features "$VM" gui ''
qvm-prefs "$VM" | grep -E '^(virt_mode|vcpus|memory|maxmem|kernel|kernelopts|netvm) '

KO=/root/e2e/GX-misc/discontig_race-$L.ko
CON=/var/log/xen/console/guest-$VM.log

boot() {
	local t
	for t in 1 2 3 4 5 6; do
		until systemctl is-active -q qubesd && qvm-ls -q "$VM" >/dev/null 2>&1; do sleep 10; done
		if qvm-check -q --running "$VM" 2>/dev/null; then qvm-kill "$VM"; sleep 3; fi
		qvm-start "$VM" && break
		sleep 15
	done
	qvm-check -q --running "$VM" || return 1
	qvm-run --pass-io -u root "$VM" 'cat > /home/user/discontig_race.ko' < "$KO"
}

run_mod() {	# args: module params; prints module and kernel warning lines
	qvm-run --pass-io -u root "$VM" "uname -r; nproc; insmod /home/user/discontig_race.ko $*; echo insmod_rc=\$?; rmmod discontig_race; dmesg | grep -E 'discontig_race|Bad page|BUG|WARNING|KASAN|bad_page|page dumped' ; echo tainted=\$(cat /proc/sys/kernel/tainted)"
}

# Regression first (fresh boot): normal qrexec use and the single-thread path.
boot || exit 1
echo "-- regression: qrexec"
qvm-run --pass-io "$VM" 'echo qrexec-ok; uname -r; id -un' ; echo "qvm-run rc=$?"
qvm-run --pass-io -u root "$VM" 'systemctl is-system-running; dmesg | grep -cE "Bad page|BUG:|WARNING:|KASAN"' ; echo "rc=$?"
echo "-- regression: single thread, order 9 (no array growth)"
run_mod mode=single order=9
echo "-- regression: single thread, order 10 (grows the array through alloc_discontig_frames)"
run_mod mode=single order=10
qvm-shutdown --wait --timeout 120 "$VM"

# Race: one race per boot (afterwards discontig_frames_order is 11).
i=0; tries=0
while [ "$i" -lt "$N" ] && [ "$tries" -lt $((N * 2)) ]; do
	tries=$((tries + 1))
	echo "-- race boot $((i + 1)) (try $tries)"
	boot || { echo "boot failed"; continue; }
	i=$((i + 1))
	run_mod mode=race | tee "$D/race-$i.txt"
	qvm-shutdown --wait --timeout 120 "$VM" || qvm-kill "$VM"
done
cp "$CON" "$D/console-all.log" 2>/dev/null

echo "== summary $L"
grep -ho "RESULT [A-Z_]*" "$D"/race-*.txt | sort | uniq -c
echo "boots with 'Bad page state':" $(grep -l 'Bad page' "$D"/race-*.txt 2>/dev/null | wc -l)
echo "== done $(date -u +%FT%TZ)"
