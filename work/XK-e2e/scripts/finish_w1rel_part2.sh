set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1"

echo "=== [2b] Stock xen-hvm-mtrr-save with xl console capturing guest rdmsr before & after xl save/restore ==="
$SSH 'bash -s' << 'MTRR3' > "$LANE/proof/xen-hvm-mtrr-save-1/stock-e2e.log" 2>&1
set -euo pipefail
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-mtrr-save/test-hvm64-xke2e-mtrr-save.cfg > /tmp/mtrr-xtf.cfg
echo 'vga = "none"' >> /tmp/mtrr-xtf.cfg
echo 'nographic = 1' >> /tmp/mtrr-xtf.cfg
rm -f /tmp/mtrr-xtf.chk /tmp/mtrr-guest-pre.log /tmp/mtrr-guest-post.log
xl create /tmp/mtrr-xtf.cfg
D=$(xl domid test-hvm64-xke2e-mtrr-save)
timeout 1.5 xl console "$D" </dev/null > /tmp/mtrr-guest-pre.log 2>&1 || true
echo "--- Guest console PRE-SAVE ---"
cat /tmp/mtrr-guest-pre.log
echo "--- Dom0 xen-hvmctx PRE-SAVE ---"
xen-hvmctx "$D" | grep -A 10 "MTRR:"
xl save "$D" /tmp/mtrr-xtf.chk
xl restore /tmp/mtrr-xtf.chk
D2=$(xl domid test-hvm64-xke2e-mtrr-save)
echo "--- Dom0 xen-hvmctx POST-RESTORE ---"
xen-hvmctx "$D2" | grep -A 10 "MTRR:"
timeout 10 xl console "$D2" </dev/null > /tmp/mtrr-guest-post.log 2>&1 || true
echo "--- Guest console POST-RESTORE ---"
cat /tmp/mtrr-guest-post.log
rm -f /tmp/mtrr-xtf.chk
MTRR3
cat "$LANE/proof/xen-hvm-mtrr-save-1/stock-e2e.log"

echo "=== [4] Stock & Patched xen-vchan-socket-proxy-eagain over real Xen vchan (dom0 <-> PVH Linux domU) ==="
$SSH 'bash -s' << 'VCHAN2' > "$LANE/proof/xen-vchan-socket-proxy-eagain-1/e2e-vchan.log" 2>&1
set -euo pipefail
# Build a PVH-ready guest initramfs copy that writes to /dev/hvc0 instead of /dev/ttyS0
mkdir -p /tmp/pvhroot
( cd /tmp/pvhroot && zcat /root/e2e/guest/guest-initrd.img | cpio -idm 2>/dev/null )
sed -i 's|/dev/ttyS0|/dev/hvc0|g' /tmp/pvhroot/init
( cd /tmp/pvhroot && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -1 > /tmp/pvh-initrd.img )
rm -rf /tmp/pvhroot

cat << 'CFG' > /tmp/pvh-vchan.cfg
name = "pvh-vchan-test"
type = "pvh"
vcpus = 2
memory = 384
kernel = "/boot/vmlinuz-6.8.0-147-generic"
ramdisk = "/tmp/pvh-initrd.img"
extra = "console=hvc0 quiet"
CFG
xl destroy pvh-vchan-test 2>/dev/null || true
xl create /tmp/pvh-vchan.cfg
DOMID=$(xl domid pvh-vchan-test)
for i in $(seq 1 45); do
  if [ "$(xenstore-read /local/domain/$DOMID/data/guest_ready 2>/dev/null || true)" = "1" ]; then
    echo "PVH Linux domU ready (domid=$DOMID, t=${i}s)"
    break
  fi
  sleep 1
done

XSPATH_STOCK="data/vchan-stock"
FULL_STOCK="/local/domain/${DOMID}/${XSPATH_STOCK}"
echo "--- 1. STOCK vchan-socket-proxy under real kernel EAGAIN ---"
/root/e2e/tests/vchan_eagain_driver /usr/bin/vchan-socket-proxy "$DOMID" "$FULL_STOCK" > /tmp/vchan-drv-stock.log 2>&1 &
DRVPID=$!
sleep 0.4
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "rm -f /tmp/rx_stock.bin; ( /usr/bin/vchan-socket-proxy --mode=client 0 $FULL_STOCK - </dev/null >/tmp/rx_stock.bin 2>/tmp/cli_stock.err & CPID=\$!; sleep 3.5; kill \$CPID 2>/dev/null || true ); echo rx_bytes=\$(wc -c </tmp/rx_stock.bin); cat /tmp/cli_stock.err"
wait $DRVPID || true
for i in $(seq 1 20); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[dom0 stock driver]"
cat /tmp/vchan-drv-stock.log
echo "[domU client output]"
xenstore-read "/local/domain/$DOMID/data/out" || true

FULL_PATCH="/local/domain/${DOMID}/data/vchan-patch"
echo "--- 2. PATCHED vchan-socket-proxy under real kernel EAGAIN ---"
/root/e2e/tests/vchan_eagain_driver /root/e2e/patched-tools/vchan-socket-proxy "$DOMID" "$FULL_PATCH" > /tmp/vchan-drv-patch.log 2>&1 &
DRVPID=$!
sleep 0.4
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "rm -f /tmp/rx_patch.bin; ( /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $FULL_PATCH - </dev/null >/tmp/rx_patch.bin 2>/tmp/cli_patch.err & CPID=\$!; sleep 3.5; kill \$CPID 2>/dev/null || true ); echo rx_bytes=\$(wc -c </tmp/rx_patch.bin); tr -cd '[:print:]\n' </tmp/rx_patch.bin; echo ''"
wait $DRVPID || true
for i in $(seq 1 20); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[dom0 patched driver]"
cat /tmp/vchan-drv-patch.log
echo "[domU client output]"
xenstore-read "/local/domain/$DOMID/data/out" || true

FULL_REG="/local/domain/${DOMID}/data/vchan-reg"
echo "--- 3. Normal-use regression: 1 MiB bidirectional SHA-256 transfer over real Xen vchan ---"
dd if=/dev/urandom of=/tmp/tx_1m.bin bs=65536 count=16 status=none
SHA_TX=$(sha256sum /tmp/tx_1m.bin | awk '{print $1}')
rm -f /tmp/dom0_srv.sock /tmp/rx_echo_1m.bin
python3 - << 'PYSRV' &
import socket
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.bind("/tmp/dom0_srv.sock")
s.listen(1)
conn, _ = s.accept()
with open("/tmp/tx_1m.bin", "rb") as f:
    conn.sendall(f.read())
rx = bytearray()
while len(rx) < 1048576:
    chunk = conn.recv(65536)
    if not chunk:
        break
    rx.extend(chunk)
with open("/tmp/rx_echo_1m.bin", "wb") as f:
    f.write(rx)
conn.close()
s.close()
PYSRV
PYPID=$!
sleep 0.3
/root/e2e/patched-tools/vchan-socket-proxy --mode=server "$DOMID" "$FULL_REG" /tmp/dom0_srv.sock >/tmp/reg_srv.log 2>&1 &
VPID=$!
sleep 0.4
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "dd if=/dev/urandom of=/tmp/g_1m.bin bs=65536 count=16 2>/dev/null; echo guest_tx_sha256=\$(sha256sum /tmp/g_1m.bin | cut -d' ' -f1); /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $FULL_REG - </tmp/g_1m.bin >/tmp/g_rx_1m.bin 2>/tmp/g_reg.err & CPID=\$!; for k in \$(seq 1 40); do [ \$(wc -c </tmp/g_rx_1m.bin 2>/dev/null || echo 0) -ge 1048576 ] && break; sleep 0.25; done; kill \$CPID 2>/dev/null || true; echo guest_rx_bytes=\$(wc -c </tmp/g_rx_1m.bin) guest_rx_sha256=\$(sha256sum /tmp/g_rx_1m.bin | cut -d' ' -f1)"
for i in $(seq 1 35); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
wait $PYPID || true
kill $VPID 2>/dev/null || true
echo "dom0_tx_sha256=$SHA_TX"
echo "dom0_rx_bytes=$(wc -c </tmp/rx_echo_1m.bin) dom0_rx_sha256=$(sha256sum /tmp/rx_echo_1m.bin | awk '{print $1}')"
xenstore-read "/local/domain/$DOMID/data/out" || true
xl destroy "$DOMID"
VCHAN2
cat "$LANE/proof/xen-vchan-socket-proxy-eagain-1/e2e-vchan.log"

echo "=== [5] Stock CONFIG_DEBUG=n 02-vcpu-time-remote-update (stale post-unmap write) ==="
$SSH 'bash -s' << 'TIME_REL' > "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugn-dom0.log" 2>&1 || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
xl create -c /tmp/time64.cfg </dev/null
TIME_REL
cat "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugn-dom0.log"

echo "=== [6] Stock CONFIG_DEBUG=n 01-vpic-poll-lock (release hypervisor BUG_ON panic!) ==="
$SSH 'bash -s' << 'VPIC_REL' > "$LANE/proof/01-vpic-poll-lock-1/stock-dom0.log" 2>&1 || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vpic-race/test-hvm32-xke2e-vpic-race.cfg > /tmp/vpic.cfg
timeout 25 xl create -c /tmp/vpic.cfg </dev/null
VPIC_REL
sleep 3
cp "$VM/runs/w1rel/serial.log" "$LANE/proof/01-vpic-poll-lock-1/stock-serial.log"
"$LANE/scripts/vm_ctl.sh" stop w1rel
echo "--- Tail of stock release serial.log after 01-vpic-poll-lock ---"
tail -n 55 "$LANE/proof/01-vpic-poll-lock-1/stock-serial.log"
