#!/bin/bash
set -u
N=net-qube
DEV=dom0:00_03.4-00_00.0
W=<lab>
case ${1:?setup|start|teardown} in
setup)
    [ "$(readlink -f /sys/bus/pci/devices/0000:07:00.0)" = /sys/devices/pci0000:00/0000:00:03.4/0000:07:00.0 ] || { echo "07:00.0 is not behind 00:03.4, stop"; exit 1; }
    [ "$(ls /sys/bus/pci/devices/0000:07:00.0/net 2>/dev/null)" = enp7s0 ] || { echo "07:00.0 is not enp7s0, stop"; exit 1; }
    qvm-check -q "$N" 2>/dev/null || qvm-create -t fedora-44-xfce -l red "$N"
    qvm-prefs "$N" virt_mode hvm
    qvm-prefs "$N" vcpus 2
    qvm-prefs "$N" memory 1000
    qvm-prefs "$N" maxmem 0
    qvm-prefs "$N" netvm ''
    qvm-pci assign --required "$N" "$DEV"
    qvm-pci list --assignments "$N"
    echo "$(date -u +%FT%TZ) <lane> created $N (hvm, 2 vCPUs, 1000 MiB) with the spare I210 07:00.0 ($DEV) assigned; the uplink 06:00.0 is untouched" >> <host-change-log>
    ;;
start)
    qvm-start "$N" && qvm-run -p "$N" true
    qvm-run -p -u root "$N" 'uname -r; nproc; lspci -D -nnk -d 8086:1533'
    for f in msix-race msix-race-ctrl msix-stale; do
        qvm-run -p -u root "$N" "cat > /root/$f && chmod +x /root/$f && sha256sum /root/$f" < "$W/msix/$f"
    done
    ;;
teardown)
    qvm-shutdown --wait "$N"
    qvm-pci unassign "$N" "$DEV"
    qvm-remove -f "$N"
    echo "$(date -u +%FT%TZ) <lane> removed $N and its assignment of $DEV" >> <host-change-log>
    ;;
esac
