#!/bin/bash
set -euo pipefail
cleanup() {
  qvm-kill e2e-xenver-watch e2e-xenver-victim 2>/dev/null || true
  qvm-remove -f e2e-xenver-watch e2e-xenver-victim 2>/dev/null || true
  rm -rf /root/e2e/ENTRY-XEN-20261217-ver-ctrl
}
trap cleanup EXIT

echo "=== R4.3.2 LIVE FINDING-02 CONTROL (bare-metal-amd) START $(date -u +%FT%TZ) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "release=$(cat /etc/qubes-release)"
rpm -q xen-hypervisor xen-runtime qubes-core-dom0
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo na)"
ps -ef | grep -E 'xenstored|oxenstored' | grep -v grep

python3 - <<'PY'
import socket, struct
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("/run/xenstored/socket")
def req(t, payload):
    s.sendall(struct.pack("<IIII", t, 1, 0, len(payload)) + payload)
    hdr = s.recv(16)
    rt, rid, tid, rlen = struct.unpack("<IIII", hdr)
    body = b""
    while len(body) < rlen:
        body += s.recv(rlen - len(body))
    return rt, body
print("dom0 XS_GET_PERMS(@releaseDomain):", req(3, b"@releaseDomain\x00"))
print("dom0 XS_GET_PERMS(@introduceDomain):", req(3, b"@introduceDomain\x00"))
PY

qvm-remove -f e2e-xenver-watch e2e-xenver-victim 2>/dev/null || true
qvm-create -l gray --template fedora-44-xfce e2e-xenver-watch
qvm-create -l gray --template fedora-44-xfce e2e-xenver-victim
qvm-prefs e2e-xenver-watch memory 400
qvm-prefs e2e-xenver-watch maxmem 400
qvm-prefs e2e-xenver-watch netvm ""
qvm-prefs e2e-xenver-victim memory 400
qvm-prefs e2e-xenver-victim maxmem 400
qvm-prefs e2e-xenver-victim netvm ""

qvm-start e2e-xenver-watch
qvm-start e2e-xenver-victim
WATCH_DOMID=$(xl domid e2e-xenver-watch)
VICTIM_DOMID=$(xl domid e2e-xenver-victim)
echo "WATCH_DOMID=$WATCH_DOMID VICTIM_DOMID=$VICTIM_DOMID"

qvm-run --pass-io -u root e2e-xenver-watch 'cat > /tmp/xs_guest_watch.py' < /root/e2e/ENTRY-XEN-20261217-ver-ctrl/xs_guest_watch.py
qvm-run --pass-io -u root e2e-xenver-watch "nohup python3 -u /tmp/xs_guest_watch.py $VICTIM_DOMID >/tmp/xs_guest.log 2>&1 </dev/null & echo WATCHER_PID=\$!" </dev/null
for i in $(seq 1 25); do
  if qvm-run --pass-io e2e-xenver-watch 'grep -q READY_WATCHING /tmp/xs_guest.log 2>/dev/null' </dev/null; then
    echo "READY at ${i}s"
    break
  fi
  sleep 1
done
echo "=== Initial watcher log (before shutdown) ==="
qvm-run --pass-io e2e-xenver-watch 'cat /tmp/xs_guest.log' </dev/null
echo "=== Shutdown e2e-xenver-victim (domid=$VICTIM_DOMID) on live R4.3.2 ==="
qvm-shutdown --wait e2e-xenver-victim
sleep 2
qvm-run --pass-io e2e-xenver-watch 'touch /tmp/xs_stop' </dev/null
sleep 1
echo "=== Final watcher log inside e2e-xenver-watch (R4.3.2 bare-metal-amd) ==="
qvm-run --pass-io e2e-xenver-watch 'cat /tmp/xs_guest.log' </dev/null
qvm-shutdown --wait e2e-xenver-watch
echo "=== R4.3.2 LIVE CONTROL END $(date -u +%FT%TZ) ==="
