#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"

PORT=22903
P="$LANE/proof/xen-vchan-socket-proxy-eagain-1"
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

"$LANE/scripts/vm_ctl.sh" start vchan5 "$PORT" stock-debugn
cat "$LANE/scripts/tests/vchan_eagain_driver" | $SSH "cat > /root/e2e/tests/vchan_eagain_driver && chmod +x /root/e2e/tests/vchan_eagain_driver"
outlog="$P/e2e-vchan.log"
echo "$HOST_INFO" > "$outlog"
$SSH 'bash -s' << 'DOM0' >> "$outlog" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true

mkdir -p /tmp/pvroot/usr/lib
( cd /tmp/pvroot && zcat /root/e2e/guest/guest-initrd.img | cpio -idm 2>/dev/null )
mkdir -p /tmp/pvroot/lib/x86_64-linux-gnu; cp -a /lib/x86_64-linux-gnu/libgcc_s.so* /tmp/pvroot/lib/x86_64-linux-gnu/; cp -a /usr/lib/libxen*.so* /usr/lib/libxl*.so* /tmp/pvroot/usr/lib/ 2>/dev/null || true
find /tmp/pvroot/lib/modules -name '*.ko.zst' -exec zstd -d -q --rm {} \;
sed -i 's|/dev/ttyS0|/dev/hvc0|g' /tmp/pvroot/init
# Explicitly insmod uncompressed xen-*.ko with busybox insmod and create /dev/xen/* symlinks!
cat << 'INS' > /tmp/pvroot/load_xen_devs.sh
#!/bin/sh
for ko in $(find /lib/modules -name 'xen-evtchn.ko' -o -name 'xen-gntdev.ko' -o -name 'xen-gntalloc.ko' -o -name 'xen-privcmd.ko' -o -name 'xenfs.ko'); do
  /bin/busybox insmod "$ko" 2>/dev/null || true
done
mkdir -p /dev/xen
for f in /dev/xen!*; do
  [ -e "$f" ] && ln -sf "$f" "/dev/xen/${f#/dev/xen!}"
done
INS
chmod +x /tmp/pvroot/load_xen_devs.sh
sed -i '/modprobe xen-gntalloc/a /load_xen_devs.sh' /tmp/pvroot/init
( cd /tmp/pvroot && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -1 > /tmp/pv-initrd.img )
rm -rf /tmp/pvroot

cat << 'CFG' > /tmp/pv-vchan.cfg
name = "pv-vchan-domu"
type = "pv"
vcpus = 2
memory = 384
kernel = "/boot/vmlinuz-6.8.0-147-generic"
ramdisk = "/tmp/pv-initrd.img"
extra = "console=hvc0 quiet"
CFG
xl create /tmp/pv-vchan.cfg
DOMID=$(xl domid pv-vchan-domu)
for i in $(seq 1 45); do
  if [ "$(xenstore-read /local/domain/$DOMID/data/guest_ready 2>/dev/null || true)" = "1" ]; then
    echo "PV Linux DomU ready: domid=$DOMID (t=${i}s)"
    break
  fi
  sleep 1
done

xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "ls -la /dev/xen/"
for i in $(seq 1 15); do [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break; sleep 0.3; done
echo "--- DomU /dev/xen device nodes ---"
xenstore-read "/local/domain/$DOMID/data/out"

FULL_STOCK="/local/domain/${DOMID}/data/vchan-stock"
echo "=== 1. STOCK vchan-socket-proxy over real Xen vchan (Dom0 <-> DomU $DOMID) under real kernel EAGAIN ==="
/root/e2e/tests/vchan_eagain_driver /usr/bin/vchan-socket-proxy "$DOMID" "$FULL_STOCK" > /tmp/drv-stock.log 2>&1 &
DRVPID=$!
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "export LD_LIBRARY_PATH=/usr/lib:/lib/x86_64-linux-gnu; rm -f /tmp/rx_stock.bin /tmp/cli_stock.err; ( ( echo CLIENT_CONNECTED; sleep 4 ) | /usr/bin/vchan-socket-proxy --mode=client 0 $FULL_STOCK - >/tmp/rx_stock.bin 2>/tmp/cli_stock.err & CPID=\$!; sleep 4.5; kill \$CPID 2>/dev/null || true ); echo domU_rx_bytes=\$(wc -c </tmp/rx_stock.bin); cat /tmp/cli_stock.err || true"
wait $DRVPID || true
for i in $(seq 1 25); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[Dom0 stock vchan-socket-proxy status]"
cat /tmp/drv-stock.log
echo "[DomU vchan client received]"
xenstore-read "/local/domain/$DOMID/data/out" || true

FULL_PATCH="/local/domain/${DOMID}/data/vchan-patch"
echo "=== 2. PATCHED vchan-socket-proxy over real Xen vchan (Dom0 <-> DomU $DOMID) under real kernel EAGAIN ==="
/root/e2e/tests/vchan_eagain_driver /root/e2e/patched-tools/vchan-socket-proxy "$DOMID" "$FULL_PATCH" > /tmp/drv-patch.log 2>&1 &
DRVPID=$!
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "export LD_LIBRARY_PATH=/usr/lib:/lib/x86_64-linux-gnu; rm -f /tmp/rx_patch.bin /tmp/cli_patch.err; ( ( echo CLIENT_CONNECTED; sleep 4 ) | /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $FULL_PATCH - >/tmp/rx_patch.bin 2>/tmp/cli_patch.err & CPID=\$!; sleep 4.5; kill \$CPID 2>/dev/null || true ); echo domU_rx_bytes=\$(wc -c </tmp/rx_patch.bin); echo domU_rx_text=\$(tr -cd '[:print:]' </tmp/rx_patch.bin)"
wait $DRVPID || true
for i in $(seq 1 25); do
  [ "$(xenstore-read /local/domain/$DOMID/data/done 2>/dev/null || true)" = "1" ] && break
  sleep 0.5
done
echo "[Dom0 patched vchan-socket-proxy status]"
cat /tmp/drv-patch.log
echo "[DomU vchan client received]"
xenstore-read "/local/domain/$DOMID/data/out" || true

FULL_REG="/local/domain/${DOMID}/data/vchan-reg"
echo "=== 3. Normal-use regression: 1 MiB bidirectional SHA-256 payload over real Xen vchan ==="
dd if=/dev/urandom of=/tmp/tx_1m.bin bs=65536 count=16 status=none
SHA_TX=$(sha256sum /tmp/tx_1m.bin | awk '{print $1}')
rm -f /tmp/dom0_srv.sock /tmp/rx_echo_1m.bin
python3 - << 'PYSRV' &
import socket
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(25.0)
s.bind("/tmp/dom0_srv.sock")
s.listen(1)
conn, _ = s.accept()
conn.settimeout(25.0)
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
sleep 0.5
xenstore-rm "/local/domain/$DOMID/data/done" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/cmd" "export LD_LIBRARY_PATH=/usr/lib:/lib/x86_64-linux-gnu; dd if=/dev/urandom of=/tmp/g_1m.bin bs=65536 count=16 2>/dev/null; echo domU_tx_sha256=\$(sha256sum /tmp/g_1m.bin | cut -d' ' -f1); ( cat /tmp/g_1m.bin; sleep 3 ) | /root/e2e/patched-tools/vchan-socket-proxy --mode=client 0 $FULL_REG - >/tmp/g_rx_1m.bin 2>/tmp/g_reg.err & CPID=\$!; for k in \$(seq 1 40); do [ \$(wc -c </tmp/g_rx_1m.bin 2>/dev/null || echo 0) -ge 1048576 ] && break; sleep 0.25; done; kill \$CPID 2>/dev/null || true; echo domU_rx_bytes=\$(wc -c </tmp/g_rx_1m.bin) domU_rx_sha256=\$(sha256sum /tmp/g_rx_1m.bin | cut -d' ' -f1)"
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
DOM0
cp "$VM/runs/vchan5/serial.log" "$P/serial-vchan.log"
"$LANE/scripts/vm_ctl.sh" stop vchan5
cat "$outlog"
