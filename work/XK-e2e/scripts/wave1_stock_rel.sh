set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
PORT=22881
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

mkdir -p "$LANE/proof/xen-hvm-mtrr-save-1" \
         "$LANE/proof/xen-hypfs-path-buffer-1" \
         "$LANE/proof/xen-libxl-qmp-early-reply-1" \
         "$LANE/proof/xen-vchan-socket-proxy-eagain-1" \
         "$LANE/proof/02-vcpu-time-remote-update-1" \
         "$LANE/proof/01-vpic-poll-lock-1"

"$LANE/scripts/vm_ctl.sh" start w1rel "$PORT" stock-debugn \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"

echo "=== [1/6] Stock xen-hvm-mtrr-save ==="
$SSH 'bash -s' << 'MTRR_STOCK' > "$LANE/proof/xen-hvm-mtrr-save-1/stock-dom0.log" 2>&1
set -euo pipefail
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler" || true
cat << 'CFG' > /tmp/hvm-mtrr.cfg
name = "hvm-mtrr-test"
type = "hvm"
vcpus = 2
memory = 512
disk = [ 'format=raw, vdev=hda, access=rw, backendtype=qdisk, target=/root/e2e/guest/hvm-guest.img' ]
serial = 'file:/tmp/hvm-mtrr-serial.log'
on_reboot = 'destroy'
CFG
rm -f /tmp/hvm-mtrr-serial.log /tmp/mtrr.chk
xl create /tmp/hvm-mtrr.cfg
DOMID=$(xl domid hvm-mtrr-test)
echo "Created HVM guest domid=$DOMID; waiting for guest_ready..."
for i in $(seq 1 60); do
  if [ "$(xenstore-read /local/domain/$DOMID/data/guest_ready 2>/dev/null || true)" = "1" ]; then
    break
  fi
  sleep 1
done

echo "--- PRE-SAVE guest serial boot MTRR dump ---"
cat /tmp/hvm-mtrr-serial.log
echo "--- PRE-SAVE dom0 xen-hvmctx MTRR record ---"
xen-hvmctx "$DOMID" | grep -A 22 "MTRR"

echo "--- Running xl save / xl restore ---"
xl save "$DOMID" /tmp/mtrr.chk
xl restore /tmp/mtrr.chk
NEW_DOMID=$(xl domid hvm-mtrr-test)
echo "Restored HVM guest domid=$NEW_DOMID"

echo "--- POST-RESTORE dom0 xen-hvmctx MTRR record ---"
xen-hvmctx "$NEW_DOMID" | grep -A 22 "MTRR"

echo "--- POST-RESTORE guest live MSR & /proc/mtrr read via XenStore RPC ---"
xenstore-rm "/local/domain/$NEW_DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$NEW_DOMID/data/cmd" "/root/e2e/tests/mtrr_dump && cat /proc/mtrr"
for i in $(seq 1 25); do
  if [ "$(xenstore-read /local/domain/$NEW_DOMID/data/done 2>/dev/null || true)" = "1" ]; then
    break
  fi
  sleep 0.5
done
xenstore-read "/local/domain/$NEW_DOMID/data/out"
xl destroy "$NEW_DOMID"
rm -f /tmp/mtrr.chk
MTRR_STOCK
cat "$LANE/proof/xen-hvm-mtrr-save-1/stock-dom0.log"

echo "=== [2/6] Stock xen-hypfs-path-buffer ==="
$SSH '/root/e2e/tests/hypfs_race 100000 || true' > "$LANE/proof/xen-hypfs-path-buffer-1/stock-race.log" 2>&1
cat "$LANE/proof/xen-hypfs-path-buffer-1/stock-race.log"

echo "=== [3/6] Stock & Patched xen-libxl-qmp-early-reply ==="
$SSH 'bash -s' << 'QMP_E2E' > "$LANE/proof/xen-libxl-qmp-early-reply-1/e2e-qmp.log" 2>&1
set -euo pipefail
cat << 'CFG' > /tmp/hvm-qmp.cfg
name = "hvm-qmp-test"
type = "hvm"
vcpus = 2
memory = 512
disk = [ 'format=raw, vdev=hda, access=rw, backendtype=qdisk, target=/root/e2e/guest/hvm-guest.img' ]
serial = 'pty'
CFG
xl create /tmp/hvm-qmp.cfg
DOMID=$(xl domid hvm-qmp-test)
SOCK="/var/run/xen/qmp-libxl-${DOMID}"
[ -S "$SOCK" ] || SOCK="/run/xen/qmp-libxl-${DOMID}"
ls -la "$SOCK"

echo "--- Baseline real QEMU QMP check (stock xl) ---"
xl qemu-monitor-command "$DOMID" query-status

mv "$SOCK" "${SOCK}.real"

echo "--- Case 1 (early_caps) with STOCK libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_caps >/tmp/qmp_srv1.log 2>&1 &
SPID=$!
sleep 0.4
set +e
xl -v qemu-monitor-command "$DOMID" query-status
RC_STOCK_1=$?
set -e
wait $SPID || true
echo "STOCK early_caps exit_code=$RC_STOCK_1 (134 = SIGABRT)"

echo "--- Case 2 (early_dup) with STOCK libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_dup >/tmp/qmp_srv2.log 2>&1 &
SPID=$!
sleep 0.4
set +e
xl -v qemu-monitor-command "$DOMID" query-status
RC_STOCK_2=$?
set -e
wait $SPID || true
echo "STOCK early_dup exit_code=$RC_STOCK_2"

echo "--- Case 1 (early_caps) with PATCHED libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_caps >/tmp/qmp_srv3.log 2>&1 &
SPID=$!
sleep 0.4
set +e
LD_LIBRARY_PATH=/root/e2e/patched-tools xl -v qemu-monitor-command "$DOMID" query-status
RC_PATCH_1=$?
set -e
wait $SPID || true
echo "PATCHED early_caps exit_code=$RC_PATCH_1"

echo "--- Case 2 (early_dup) with PATCHED libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_dup >/tmp/qmp_srv4.log 2>&1 &
SPID=$!
sleep 0.4
set +e
LD_LIBRARY_PATH=/root/e2e/patched-tools xl -v qemu-monitor-command "$DOMID" query-status
RC_PATCH_2=$?
set -e
wait $SPID || true
echo "PATCHED early_dup exit_code=$RC_PATCH_2"

mv "${SOCK}.real" "$SOCK"

echo "--- Normal-use regression with PATCHED libxenlight.so against real QEMU ---"
LD_LIBRARY_PATH=/root/e2e/patched-tools xl qemu-monitor-command "$DOMID" query-status
LD_LIBRARY_PATH=/root/e2e/patched-tools xl save "$DOMID" /tmp/qmp-reg.chk
LD_LIBRARY_PATH=/root/e2e/patched-tools xl restore /tmp/qmp-reg.chk
DOMID2=$(LD_LIBRARY_PATH=/root/e2e/patched-tools xl domid hvm-qmp-test)
LD_LIBRARY_PATH=/root/e2e/patched-tools xl qemu-monitor-command "$DOMID2" query-status
LD_LIBRARY_PATH=/root/e2e/patched-tools xl destroy "$DOMID2"
rm -f /tmp/qmp-reg.chk
QMP_E2E
cat "$LANE/proof/xen-libxl-qmp-early-reply-1/e2e-qmp.log"

echo "=== [4/6] Stock & Patched xen-vchan-socket-proxy-eagain ==="
$SSH 'bash -s' << 'VCHAN_E2E' > "$LANE/proof/xen-vchan-socket-proxy-eagain-1/e2e-vchan.log" 2>&1
set -euo pipefail
cat << 'CFG' > /tmp/hvm-vchan.cfg
name = "hvm-vchan-test"
type = "hvm"
vcpus = 2
memory = 512
disk = [ 'format=raw, vdev=hda, access=rw, backendtype=qdisk, target=/root/e2e/guest/hvm-guest.img' ]
serial = 'file:/tmp/hvm-vchan-serial.log'
CFG
rm -f /tmp/hvm-vchan-serial.log
xl create /tmp/hvm-vchan.cfg
DOMID=$(xl domid hvm-vchan-test)
for i in $(seq 1 60); do
  if [ "$(xenstore-read /local/domain/$DOMID/data/guest_ready 2>/dev/null || true)" = "1" ]; then
    break
  fi
  sleep 1
done

# Give guest permission to read/write vchan path in XenStore or put path under guest's /local/domain/$DOMID/data/vchan*
XSPATH_STOCK="/local/domain/${DOMID}/data/vchan-stock"
echo "--- Running STOCK vchan-socket-proxy under real kernel EAGAIN ---"
# Start dom0 server in background via vchan_eagain_driver, and immediately connect from guest client
/root/e2e/tests/vchan_eagain_driver /usr/bin/vchan-socket-proxy "$DOMID" "$XSPATH_STOCK" > /tmp/vchan-drv-stock.log 2>&1 &
DRVPID=$!
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "rm -f /tmp/rx_stock.bin; ( /usr/bin/vchan-socket-proxy --mode=client 0 $XSPATH_STOCK - </dev/null >/tmp/rx_stock.bin 2>/tmp/cli_stock.err & CPID=\$!; sleep 3; kill \$CPID 2>/dev/null || true ); wc -c /tmp/rx_stock.bin; head -c 80 /tmp/rx_stock.bin | tr -cd '[:print:]\n'; echo ''"
wait $DRVPID || true
for i in $(seq 1 25); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[dom0 stock driver output]"
cat /tmp/vchan-drv-stock.log
echo "[domU received over live vchan from stock proxy]"
xenstore-read "/local/domain/$DOMID/data/out" || true

XSPATH_PATCH="/local/domain/${DOMID}/data/vchan-patch"
echo "--- Running PATCHED vchan-socket-proxy under real kernel EAGAIN ---"
/root/e2e/tests/vchan_eagain_driver /root/e2e/patched-tools/vchan-socket-proxy "$DOMID" "$XSPATH_PATCH" > /tmp/vchan-drv-patch.log 2>&1 &
DRVPID=$!
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "rm -f /tmp/rx_patch.bin; ( /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $XSPATH_PATCH - </dev/null >/tmp/rx_patch.bin 2>/tmp/cli_patch.err & CPID=\$!; sleep 3; kill \$CPID 2>/dev/null || true ); wc -c /tmp/rx_patch.bin; cat /tmp/rx_patch.bin"
wait $DRVPID || true
for i in $(seq 1 25); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[dom0 patched driver output]"
cat /tmp/vchan-drv-patch.log
echo "[domU received over live vchan from patched proxy]"
xenstore-read "/local/domain/$DOMID/data/out" || true

echo "--- Normal-use regression: 1 MiB bidirectional SHA-256 transfer over real Xen vchan ---"
XSPATH_REG="/local/domain/${DOMID}/data/vchan-reg"
dd if=/dev/urandom of=/tmp/tx_1m.bin bs=65536 count=16 status=none
SHA_TX=$(sha256sum /tmp/tx_1m.bin | awk '{print $1}')
rm -f /tmp/dom0_srv.sock
python3 - << 'PYSRV' &
import os, socket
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
/root/e2e/patched-tools/vchan-socket-proxy --mode=server "$DOMID" "$XSPATH_REG" /tmp/dom0_srv.sock >/tmp/reg_srv.log 2>&1 &
VPID=$!
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "dd if=/dev/urandom of=/tmp/g_1m.bin bs=65536 count=16 2>/dev/null; sha256sum /tmp/g_1m.bin; /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $XSPATH_REG - </tmp/g_1m.bin >/tmp/g_rx_1m.bin 2>/tmp/g_reg.err & CPID=\$!; for k in \$(seq 1 30); do [ \$(wc -c </tmp/g_rx_1m.bin 2>/dev/null || echo 0) -ge 1048576 ] && break; sleep 0.2; done; kill \$CPID 2>/dev/null || true; sha256sum /tmp/g_rx_1m.bin"
for i in $(seq 1 30); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
wait $PYPID || true
kill $VPID 2>/dev/null || true
echo "Dom0 sent 1MiB SHA256: $SHA_TX"
echo "Dom0 received 1MiB SHA256: $(sha256sum /tmp/rx_echo_1m.bin | awk '{print $1}')"
echo "DomU output:"
xenstore-read "/local/domain/$DOMID/data/out" || true
xl destroy "$DOMID"
VCHAN_E2E
cat "$LANE/proof/xen-vchan-socket-proxy-eagain-1/e2e-vchan.log"

echo "=== [5/6] Stock CONFIG_DEBUG=n 02-vcpu-time-remote-update (stale post-unmap write) ==="
$SSH 'bash -s' << 'TIME_REL' > "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugn-dom0.log" 2>&1 || true
set -e
xl dmesg -c >/dev/null
sed "s|@@XTFDIR@@|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
# Wait: mkcfg.py already expanded paths! Replace host LANE/xtf path with /root/e2e/xtf!
sed -i "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /tmp/time64.cfg
xl create /tmp/time64.cfg
for i in $(seq 1 30); do
  if ! xl list | grep -q "test-hvm64-xke2e-vcpu-time-race"; then
    break
  fi
  sleep 1
done
xl dmesg
TIME_REL
cat "$LANE/proof/02-vcpu-time-remote-update-1/stock-debugn-dom0.log"

echo "=== [6/6] Stock CONFIG_DEBUG=n 01-vpic-poll-lock (release hypervisor BUG_ON panic!) ==="
$SSH 'bash -s' << 'VPIC_REL' > "$LANE/proof/01-vpic-poll-lock-1/stock-dom0.log" 2>&1 || true
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vpic-race/test-hvm32-xke2e-vpic-race.cfg > /tmp/vpic.cfg
xl create /tmp/vpic.cfg
sleep 15
VPIC_REL
sleep 3
cp "$VM/runs/w1rel/serial.log" "$LANE/proof/01-vpic-poll-lock-1/stock-serial.log"
"$LANE/scripts/vm_ctl.sh" stop w1rel
echo "--- Tail of stock release serial.log after 01-vpic-poll-lock ---"
tail -n 45 "$LANE/proof/01-vpic-poll-lock-1/stock-serial.log"
