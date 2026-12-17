#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/G2-shipped-release-uefi-probe
for i in $(seq 1 60); do grep -q end_utc $r/run-info.txt 2>/dev/null && break; sleep 3; done
tr -d '\r' < $r/serial.log | grep -E "memory =|lab probe: (own|mfn 0x7ed3e|mfn 0x7f8ec|mfn 0x7ff7b|mfn 0x7ffde|mfn 0x13ffff)|flushing|Test result|FATAL|Faulting linear|CONTEXT" | sed -e 's/aligned flush //' | head -14
echo "######## kernels on aws"
ls -la /boot/ | grep -E "vmlinuz|config" | head
for c in /boot/config-*; do echo "== $c"; grep -E "^CONFIG_(XEN_PV|XEN_DOM0|XEN_PRIVCMD|XENFS|XEN_GNTDEV|XEN_DEV_EVTCHN|XEN_GRANT_DEV_ALLOC|PHYSICAL_START|PHYSICAL_ALIGN|XEN_PVHVM)=" $c; done 2>/dev/null | head -30
uname -r
