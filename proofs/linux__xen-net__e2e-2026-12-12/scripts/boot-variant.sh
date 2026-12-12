#!/bin/bash
set -euo pipefail
V=$1
L=/root/e2e/GX-net
K=$(cat "$L/KVER.$V")
MODDIR=modules-$V
case $K in *gxnk*) MODDIR=modules-nk$V ;; esac
B=e2e-gx-nb
F=e2e-gx-nf
qvm-shutdown --wait --timeout 90 $F 2>/dev/null || true
qvm-shutdown --wait --timeout 90 $B 2>/dev/null || true
qvm-prefs $B kernel "$K"
qvm-prefs $F kernel "$K"
qvm-start $B
qvm-start $F
sleep 5
mkdir -p "$L/boot-$V"
for Q in $B $F; do
	qvm-run -q -p -u root --no-gui $Q 'uname -a; echo "qube_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; cat /proc/cmdline; zcat /proc/config.gz | grep -E "CONFIG_(KASAN|KPROBES|XEN_NETDEV_(FRONTEND|BACKEND))="' | tee "$L/boot-$V/$Q.txt"
	qvm-run -q -p -u root --no-gui $Q "uname -r | grep -Fx '$K'"
	for M in nb_rx_racer.ko nf_rx_probe.ko nf_ctrl_fault.ko; do
		qvm-run -q -p -u root --no-gui $Q "cat > /root/$M" < "$L/$MODDIR/$M"
	done
	qvm-run -q -p -u root --no-gui $Q 'sha256sum /root/*.ko'
done
