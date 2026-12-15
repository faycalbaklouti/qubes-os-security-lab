#!/bin/bash
PF=0000:01:00.0
VF0=0000:01:10.0
VF1=0000:01:10.2
P_PF=dom0:00_03.0-00_00.0
P_VF0=dom0:00_03.0-00_10.0
P_VF1=dom0:00_03.0-00_10.2
U=/root/u41
L=$U/logs
mkdir -p "$L"

hdr() {
  echo "tier: nested Qubes OS lab (QEMU 8.2.2 + KVM on AWS host; emulated VT-d with snoop control; emulated igb 82576 PF and VFs); KSM on at L0, off in dom0"
  echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) dom0-kernel=$(uname -r) xen=$(xl info | awk '/^xen_version/{print $3}')"
  echo "packages: $(rpm -q qubes-core-dom0 xen-hypervisor xen-hvm-stubdom-linux libvirt-daemon-driver-libxl | tr '\n' ' ')"
}

pfif() { ls /sys/bus/pci/devices/$PF/net 2>/dev/null | head -1; }

snap() {
  local i
  i=$(pfif)
  echo "--- PF view: $1 ($(date -u +%T)Z)"
  ip -c=never link show "$i" | sed 's/^/  /'
  python3 $U/pfregs.py "$i" 2 | sed 's/^/  /'
}

xen_pci_owners() {
  xl debug-keys Q
  sleep 1
  xl dmesg | grep -E '==== PCI devices ====|0000:01:' | tail -10
}

gpy() { local q=$1 s=$2; shift 2; qvm-run --no-gui -p -u root "$q" "python3 - $*" < "$s" 2>&1; }
gfr() { local q=$1; shift; gpy "$q" $U/u41frame.py "$@"; }
dfr() { local m=$1; shift; python3 $U/u41frame.py "$m" --iface "$(pfif)" "$@" 2>&1; }

dmesg_mark() { dmesg | wc -l; }
dmesg_since() { dmesg | tail -n +$(( $1 + 1 )) | grep -E 'igb|pciback|pci 0000:01:|0000:01:10|0000:01:00|FLR|reset|sriov|vf' || true; }

start_qube() {
  local q=$1 attempt t0 rc pid last_line same
  for attempt in 1 2 3; do
    t0=$(date +%s)
    timeout 300 qvm-start "$q" > "/tmp/start-$q.out" 2>&1 &
    pid=$!
    same=0
    last_line=""
    while kill -0 "$pid" 2>/dev/null; do
      sleep 10
      local cur
      cur=$(tail -n 3 "/var/log/xen/console/guest-$q.log" 2>/dev/null | tr '\n' ' ')
      if echo "$cur" | grep -qE 'clocksource: hpet|Switch to symmetric I/O mode setup' && [ "$cur" = "$last_line" ]; then
        same=$((same + 1))
        if [ "$same" -ge 5 ]; then
          echo "qvm-start $q attempt $attempt hit nested-Xen early APIC hang after $(( $(date +%s) - t0 ))s; retrying"
          kill "$pid" 2>/dev/null || true
          qvm-kill "$q" 2>/dev/null || true
          sleep 3
          break
        fi
      else
        same=0
        last_line="$cur"
      fi
    done
    wait "$pid" 2>/dev/null
    rc=$?
    cat "/tmp/start-$q.out"
    if [ "$rc" -eq 0 ] && qvm-check --running "$q" 2>/dev/null; then
      echo "qvm-start $q rc=0 attempt=$attempt after $(( $(date +%s) - t0 ))s"
      return 0
    fi
    qvm-kill "$q" 2>/dev/null || true
    sleep 3
  done
  echo "qvm-start $q failed after 3 attempts"
  return 1
}

stop_qube() {
  qvm-shutdown --wait --timeout 120 "$1" 2>&1 || qvm-kill "$1" 2>&1
  sleep 3
}
