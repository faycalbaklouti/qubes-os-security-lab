set -euo pipefail
echo "=== R4.4 LIVE FINDING-02 VERIFICATION START $(date -u +%FT%TZ) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "release=$(cat /etc/qubes-release)"
rpm -q xen-hypervisor xen-runtime qubes-core-dom0
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo na)"
ps -ef | grep -E 'xenstored|oxenstored' | grep -v grep

echo "=== 0. Dom0 XS_GET_PERMS (stock R4.4) ==="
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

echo "=== 1. Set modest memory & start unrelated AppVMs untrusted (watcher) and vault (victim, netvm=none) ==="
for vm in untrusted vault work; do
  qvm-prefs "$vm" memory 400
  qvm-prefs "$vm" maxmem 400
  qvm-prefs "$vm" netvm ""
done
xl list
qvm-start untrusted
qvm-start vault
xl list
WATCH_DOMID=$(xl domid untrusted)
VICTIM_DOMID=$(xl domid vault)
NEXT1=$((VICTIM_DOMID + 1))
NEXT2=$((VICTIM_DOMID + 2))
echo "WATCH_DOMID=$WATCH_DOMID VICTIM_DOMID=$VICTIM_DOMID PREDICT_NEXT=$NEXT1,$NEXT2"

echo "=== 2. Check /dev/xen/xenbus perms and guest kernel inside untrusted ==="
qvm-run --pass-io untrusted 'uname -r; ls -la /dev/xen/xenbus' </dev/null

qvm-run --pass-io -u root untrusted 'cat > /tmp/xs_guest_watch.py' < /root/xs_guest_watch.py
qvm-run --pass-io -u root untrusted "nohup python3 -u /tmp/xs_guest_watch.py $VICTIM_DOMID $NEXT1 $NEXT2 >/tmp/xs_guest.log 2>&1 </dev/null & echo WATCHER_PID=\$!" </dev/null

for i in $(seq 1 25); do
  if qvm-run --pass-io untrusted 'grep -q READY_WATCHING /tmp/xs_guest.log 2>/dev/null' </dev/null; then
    echo "READY at ${i}s"
    break
  fi
  sleep 1
done

echo "=== 3. Initial watcher log inside untrusted (before shutdowns) ==="
qvm-run --pass-io untrusted 'cat /tmp/xs_guest.log' </dev/null

echo "=== 4. Phase A (STOCK R4.4): shutdown unrelated vault (domid=$VICTIM_DOMID, netvm=none) ==="
qvm-shutdown --wait vault
sleep 2
xl list
echo "=== Events inside untrusted after vault shutdown/destroy (STOCK R4.4) ==="
qvm-run --pass-io untrusted 'cat /tmp/xs_guest.log' </dev/null

echo "=== 5. Phase B (STOCK R4.4): start & shutdown unrelated work ==="
qvm-start work
WORK_DOMID=$(xl domid work)
echo "WORK_DOMID=$WORK_DOMID"
qvm-shutdown --wait work
sleep 2
echo "=== Events inside untrusted after work shutdown/destroy (STOCK R4.4) ==="
qvm-run --pass-io untrusted 'cat /tmp/xs_guest.log' </dev/null

echo "=== 6. Phase C (MITIGATION): dom0 XS_SET_PERMS(@releaseDomain, n0) ==="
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
print("dom0 XS_SET_PERMS(@releaseDomain, n0):", req(14, b"@releaseDomain\x00n0\x00"))
print("dom0 XS_GET_PERMS(@releaseDomain) after n0:", req(3, b"@releaseDomain\x00"))
PY
sleep 1
qvm-run --pass-io -u root untrusted 'echo "--- MARKER_AFTER_CHMOD_N0 ---" >> /tmp/xs_guest.log' </dev/null

echo "=== 7. Phase D (POST-MITIGATION + NORMAL-USE REGRESSION): start, qvm-run, shutdown vault ==="
qvm-start vault
VAULT2_DOMID=$(xl domid vault)
echo "VAULT2_DOMID=$VAULT2_DOMID"
echo "Regression check vault qrexec/vchan: $(qvm-run --pass-io vault 'id; uname -r' </dev/null)"
echo "Regression check untrusted qrexec/vchan: $(qvm-run --pass-io untrusted 'echo untrusted-vchan-ok' </dev/null)"
qvm-shutdown --wait vault
sleep 2
qvm-run --pass-io -u root untrusted 'touch /tmp/xs_stop' </dev/null
sleep 1
echo "=== Full final watcher log inside untrusted (R4.4) ==="
qvm-run --pass-io untrusted 'cat /tmp/xs_guest.log' </dev/null

echo "=== 8. Stop untrusted cleanly ==="
qvm-shutdown --wait untrusted
echo "=== R4.4 LIVE FINDING-02 VERIFICATION END $(date -u +%FT%TZ) ==="
