set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
PORT=22882
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

mkdir -p "$LANE/proof/03-gnttab-eperm-1" \
         "$LANE/proof/02-vcpu-time-remote-update-1"

echo "=== [A] Stock CONFIG_DEBUG=y 03-gnttab-eperm (ASSERT_UNREACHABLE panic) ==="
"$LANE/scripts/vm_ctl.sh" start w1dbg1 "$PORT" stock-debugy \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"

$SSH 'bash -s' << 'GNT_DBG' > "$LANE/proof/03-gnttab-eperm-1/stock-dom0.log" 2>&1 || true
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler" || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-gnttab-eperm/test-hvm64-xke2e-gnttab-eperm.cfg > /tmp/gnt.cfg
xl create /tmp/gnt.cfg
sleep 5
GNT_DBG
sleep 3
cp "$VM/runs/w1dbg1/serial.log" "$LANE/proof/03-gnttab-eperm-1/stock-serial.log"
"$LANE/scripts/vm_ctl.sh" stop w1dbg1
echo "--- Tail of stock debug serial.log after 03-gnttab-eperm ---"
tail -n 45 "$LANE/proof/03-gnttab-eperm-1/stock-serial.log"

echo "=== [B] Stock CONFIG_DEBUG=y 02-vcpu-time-remote-update (unmapped vmap #PF panic) ==="
"$LANE/scripts/vm_ctl.sh" start w1dbg2 "$PORT" stock-debugy \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"

$SSH 'bash -s' << 'TIME_DBG' > "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugy-dom0.log" 2>&1 || true
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler" || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
xl create /tmp/time64.cfg
sleep 15
TIME_DBG
sleep 3
cp "$VM/runs/w1dbg2/serial.log" "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugy-serial.log"
"$LANE/scripts/vm_ctl.sh" stop w1dbg2
echo "--- Tail of stock debug serial.log after 02-vcpu-time-remote-update ---"
tail -n 45 "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugy-serial.log"
