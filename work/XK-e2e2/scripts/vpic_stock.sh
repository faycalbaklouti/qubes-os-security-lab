#!/bin/bash
# usage: vpic_stock.sh <inst> <port> <xentag> <pin-cpus|none> <outdir> <max_minutes>
set -uo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; pin=$4; P=$5; maxm=$6
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag pin=$pin" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
QPID=$(cat "$VM/runs/$inst/qemu.pid")
if [ "$pin" != none ]; then taskset -a -p -c "$pin" "$QPID" >/dev/null; echo "qemu threads pinned to host CPUs $pin" >> "$LOG"; fi
tar -C "$LANE/xtf" -cf - tests/xke2e-vpic-race2 | $SSH "tar -C /root/e2e/xtf -xf -"
$SSH "bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler|xen_changeset"
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vpic-race2/test-hvm32-xke2e-vpic-race2.cfg > /tmp/vpic.cfg
echo "serial = \"pty\"" >> /tmp/vpic.cfg
grep -E "vcpus|serial" /tmp/vpic.cfg
xl create /tmp/vpic.cfg
nohup sh -c "xl console -t pv test-hvm32-xke2e-vpic-race2 > /root/pvcon.log 2>&1" </dev/null >/dev/null 2>&1 &
sleep 2
DOM0
end=$(( $(date +%s) + maxm*60 ))
while [ $(date +%s) -lt $end ]; do
  if grep -aqE "Xen BUG|Panic on CPU|FATAL" "$VM/runs/$inst/serial.log"; then echo "$(date -u +%T) HYPERVISOR CRASH seen on serial" >> "$LOG"; sleep 5; break; fi
  out=$(timeout 60 $SSH "xl list | grep race2; /usr/lib/xen/bin/xenctx 1 0 2>/dev/null | grep -E \"^ecx|eax:\" | head -1; cat /root/pvcon.log | tr -d \"\\r\" | tail -n 4" 2>&1)
  echo "$(date -u +%T) $out" | tr "\n" " " >> "$LOG"; echo >> "$LOG"
  if echo "$out" | grep -q "Test result"; then break; fi
  if [ -z "$out" ]; then echo "(ssh no answer)" >> "$LOG"; sleep 30; continue; fi
  if ! echo "$out" | grep -q race2; then
    if grep -aqE "Xen BUG|Panic on CPU|FATAL" "$VM/runs/$inst/serial.log"; then continue; fi
    echo "domain gone" >> "$LOG"; break
  fi
  sleep 60
done
timeout 20 $SSH "cat /root/pvcon.log" >> "$LOG" 2>&1
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
