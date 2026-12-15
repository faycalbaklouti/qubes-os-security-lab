#!/bin/bash
# usage: ioreq_run.sh <inst> <port> <xentag> <outdir>
set -uo pipefail
LANE=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; P=$4
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag xen_gz_sha256=$(sha256sum "$LANE/builds/$tag/xen.gz" | cut -c1-16)" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
tar -C "$LANE/xtf" -cf - tests/expu19v-ioreq-check tests/selftest | $SSH "mkdir -p /root/e2e/xtf && tar -C /root/e2e/xtf -xf -"
scp -q -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" "$LANE/bin/expu19v_set_target" root@127.0.0.1:/root/e2e/expu19v_set_target
$SSH "bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler"
cat << 'CFG' > /tmp/target.cfg
name = "hvm-target"
type = "hvm"
vcpus = 1
memory = 128
vga = "none"
nographic = 1
CFG
xl create -p /tmp/target.cfg
TDOM=$(xl domid hvm-target)
echo "paused HVM target domid=$TDOM"
cat << CFG > /tmp/stub.cfg
name = "pv-stub"
type = "pv"
vcpus = 1
memory = 64
kernel = "/root/e2e/xtf/tests/expu19v-ioreq-check/test-pv64-expu19v-ioreq-check"
extra = "target=$TDOM all=0"
on_reboot = "destroy"
on_poweroff = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/stub.cfg
SDOM=$(xl domid pv-stub)
/root/e2e/expu19v_set_target "$SDOM" "$TDOM"
( sleep 0.2; xl unpause "$SDOM" ) &
timeout 15 xl console "$SDOM" </dev/null || true
wait || true
xl list
xl destroy "$SDOM" 2>/dev/null || true
xl destroy "$TDOM" 2>/dev/null || true
echo "--- XTF hvm64 selftest afterwards ---"
sed -E "s|/srv/qubes-lab/runs/[^\"]*/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
timeout 30 xl create -c /tmp/st.cfg </dev/null
echo "[selftest exit=$?]"
DOM0
sleep 2
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
