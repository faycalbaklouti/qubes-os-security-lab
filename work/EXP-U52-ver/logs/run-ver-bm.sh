#!/bin/bash
set -u
export LC_ALL=C

BASE="/root/e2e/EXP-U52-ver"
LOG="$BASE/air-real-v023-3arm-bm.log"
POL="/etc/qubes/policy.d/29-e2e-u52v-air.policy"
exec > >(tee "$LOG") 2>&1

cleanup() {
    echo "=== CLEANUP ==="
    rm -f "$POL"
    qvm-kill e2e-u52v-work e2e-u52v-relay 2>/dev/null || true
    qvm-remove -f remote-u52v-dev1 remote-u52v-secret2 2>/dev/null || true
    qvm-remove -f e2e-u52v-work e2e-u52v-relay 2>/dev/null || true
    echo "remaining u52v qubes: $(qvm-ls --raw-list | grep -i u52v || echo none)"
    echo "remaining u52v policies: $(ls /etc/qubes/policy.d/ | grep -i u52v || echo none)"
    echo "cleanup done"
}
trap cleanup EXIT

echo "=== ENVIRONMENT ==="
echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "ksm=bare metal perf3bm, KSM off (ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo na))"
uname -r
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0
xl info | grep -E 'xen_version|total_memory|free_memory'
sha256sum "$BASE/stage/relay-call" "$BASE/stage/qubes-air-agent" "$BASE/stage/qubesair.GrpcProxy" "$BASE/stage/qubesair.SSHProxy" "$BASE/stage/qubesair.ConnectDesktop"

echo "=== CREATE THROWAWAY QUBES ==="
qvm-remove -f remote-u52v-dev1 remote-u52v-secret2 2>/dev/null || true
qvm-remove -f e2e-u52v-work e2e-u52v-relay 2>/dev/null || true
qvm-create --class AppVM --template fedora-44-xfce --label blue --property netvm='' --property memory=600 --property maxmem=1000 --property vcpus=1 e2e-u52v-work
qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm='' --property memory=800 --property maxmem=1200 --property vcpus=2 e2e-u52v-relay
qvm-tags e2e-u52v-work add e2e-u52v-remote-work
qvm-tags e2e-u52v-relay add e2e-u52v-relay

# Tagged in-scope RemoteVM
qvm-create --class RemoteVM --label gray remote-u52v-dev1
qvm-prefs remote-u52v-dev1 relayvm e2e-u52v-relay
qvm-prefs remote-u52v-dev1 transport_rpc qubesair.GrpcProxy
qvm-prefs remote-u52v-dev1 remote_name dev1
qvm-tags remote-u52v-dev1 add e2e-u52v-remote-zone

# Untagged out-of-scope RemoteVM (NO e2e-u52v-remote-zone tag)
qvm-create --class RemoteVM --label red remote-u52v-secret2
qvm-prefs remote-u52v-secret2 relayvm e2e-u52v-relay
qvm-prefs remote-u52v-secret2 transport_rpc qubesair.GrpcProxy
qvm-prefs remote-u52v-secret2 remote_name secret2

qvm-start e2e-u52v-work e2e-u52v-relay

echo "=== STAGE SHIPPED v0.2.3 BINARIES & START REAL AGENTS IN e2e-u52v-relay ==="
tar -C "$BASE/stage" -cf - . | qvm-run --pass-io -u root e2e-u52v-relay 'mkdir -p /tmp/u52v-stage && tar -C /tmp/u52v-stage -xf -'

qvm-run --pass-io -u root e2e-u52v-relay 'bash -s' <<'RELAY_SETUP'
set -euo pipefail
mkdir -p /etc/qubes-rpc /rw/config/qubesair-relay /usr/local/bin /tmp/u52v-agent-rpc /tmp/u52v-secret-dev1 /tmp/u52v-secret-secret2 /run/qubes-air-desktop
cp /tmp/u52v-stage/relay-call /usr/local/bin/relay-call
cp /tmp/u52v-stage/qubes-air-agent /usr/local/bin/qubes-air-agent
chmod 755 /usr/local/bin/relay-call /usr/local/bin/qubes-air-agent
cp /tmp/u52v-stage/qubesair.GrpcProxy /etc/qubes-rpc/qubesair.GrpcProxy
cp /tmp/u52v-stage/qubesair.SSHProxy /etc/qubes-rpc/qubesair.SSHProxy
cp /tmp/u52v-stage/qubesair.ConnectDesktop /etc/qubes-rpc/qubesair.ConnectDesktop
chmod 755 /etc/qubes-rpc/qubesair.GrpcProxy /etc/qubes-rpc/qubesair.SSHProxy /etc/qubes-rpc/qubesair.ConnectDesktop
cp /tmp/u52v-stage/qubes-rpc/* /tmp/u52v-agent-rpc/
chmod 755 /tmp/u52v-agent-rpc/*

cp /tmp/u52v-stage/pki/relay.crt /tmp/u52v-stage/pki/relay.key /tmp/u52v-stage/pki/ca.crt /rw/config/qubesair-relay/
chown -R user:user /rw/config/qubesair-relay
chmod 600 /rw/config/qubesair-relay/relay.key
chmod 644 /rw/config/qubesair-relay/relay.crt /rw/config/qubesair-relay/ca.crt

printf 'SECRET_FROM_DEV1_REMOTE_AGENT\n' > /tmp/u52v-secret-dev1/flag.txt
printf 'SECRET_FROM_UNTAGGED_SECRET2_AGENT\n' > /tmp/u52v-secret-secret2/flag.txt
chmod 644 /tmp/u52v-secret-dev1/flag.txt /tmp/u52v-secret-secret2/flag.txt
chown user:user /run/qubes-air-desktop
chmod 755 /run/qubes-air-desktop

# Mock ssh ONLY for the SSHProxy arm (SSHProxy targets a remote Qubes host's qrexec-client-vm)
mkdir -p /home/user/.ssh
touch /home/user/.ssh/config
chown -R user:user /home/user/.ssh
if [ ! -e /usr/bin/ssh.real ] && [ -e /usr/bin/ssh ]; then mv /usr/bin/ssh /usr/bin/ssh.real; fi
cat > /usr/bin/ssh <<'MOCKSSH'
#!/bin/sh
echo "SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=${QREXEC_REMOTE_DOMAIN:-} ARGV=$*"
MOCKSSH
chmod 755 /usr/bin/ssh

# Tiny stdlib revocation HTTP server serving pre-signed CA revocation JSON
cat > /tmp/u52v-rev-server.py <<'REVPY'
from http.server import BaseHTTPRequestHandler, HTTPServer

BODY = open("/tmp/u52v-stage/pki/revocations.json", "rb").read()

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(BODY)))
        self.end_headers()
        self.wfile.write(BODY)
    def log_message(self, *args):
        pass

HTTPServer(("127.0.0.1", 18080), H).serve_forever()
REVPY

# Tiny UID-1000 Unix socket simulating Xpra at /run/qubes-air-desktop/xpra.sock
cat > /tmp/u52v-xpra-sock.py <<'XPRAPY'
import os, socket

SOCK = "/run/qubes-air-desktop/xpra.sock"
if os.path.exists(SOCK):
    os.unlink(SOCK)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.bind(SOCK)
os.chmod(SOCK, 0o666)
s.listen(16)
while True:
    conn, _ = s.accept()
    try:
        conn.settimeout(2.0)
        data = b""
        try:
            data = conn.recv(4096)
        except socket.timeout:
            pass
        with open("/tmp/u52v-xpra.log", "a") as f:
            f.write(f"XPRA_ACCEPTED uid={os.getuid()} bytes={data!r}\n")
        conn.sendall(b"XPRA_DESKTOP_SOCKET_REACHED_UID1000\n")
    finally:
        conn.close()
XPRAPY

systemd-run --unit=u52v-rev /usr/bin/python3 /tmp/u52v-rev-server.py
systemd-run --unit=u52v-xpra --uid=1000 --gid=1000 /usr/bin/python3 /tmp/u52v-xpra-sock.py
sleep 0.5

systemd-run --unit=u52v-agent-dev1 \
  --setenv=QUBESAIR_EXEC_ALLOW=/usr/bin/id \
  --setenv=QUBESAIR_FILECOPY_ROOTS=/tmp/u52v-secret-dev1 \
  /usr/local/bin/qubes-air-agent \
  --listen 127.0.0.1:8443 \
  --remote-name u52v-dev1 \
  --service-dir /tmp/u52v-agent-rpc \
  --allow qubesair.Ping,qubesair.Exec,qubesair.FileCopy,qubesair.UnlockData,qubesair.RekeyData \
  --ca /tmp/u52v-stage/pki/ca.crt \
  --cert /tmp/u52v-stage/pki/agent-dev1.crt \
  --key /tmp/u52v-stage/pki/agent-dev1.key \
  --revocation-url http://127.0.0.1:18080/pki/revocations

systemd-run --unit=u52v-agent-secret2 \
  --setenv=QUBESAIR_EXEC_ALLOW=/usr/bin/id \
  --setenv=QUBESAIR_FILECOPY_ROOTS=/tmp/u52v-secret-secret2 \
  /usr/local/bin/qubes-air-agent \
  --listen 127.0.0.1:8444 \
  --remote-name u52v-secret2 \
  --service-dir /tmp/u52v-agent-rpc \
  --allow qubesair.Ping,qubesair.Exec,qubesair.FileCopy,qubesair.UnlockData \
  --ca /tmp/u52v-stage/pki/ca.crt \
  --cert /tmp/u52v-stage/pki/agent-secret2.crt \
  --key /tmp/u52v-stage/pki/agent-secret2.key \
  --revocation-url http://127.0.0.1:18080/pki/revocations

sleep 1.0
systemctl is-active u52v-rev u52v-xpra u52v-agent-dev1 u52v-agent-secret2
ls -la /run/qubes-air-desktop/xpra.sock
/usr/local/bin/relay-call -version
/usr/local/bin/qubes-air-agent --version
RELAY_SETUP

qubesdb-write -d e2e-u52v-relay /remote-endpoint/remote-u52v-dev1 127.0.0.1:8443
qubesdb-write -d e2e-u52v-relay /remote-endpoint/remote-u52v-secret2 127.0.0.1:8444
qubesdb-write -d e2e-u52v-relay /remote/remote-u52v-dev1 dev1
qubesdb-write -d e2e-u52v-relay /remote/remote-u52v-secret2 secret2

write_stock_policy() {
cat > "$POL" <<'EOF'
# Matches slchris/qubes-salt-config grpc-policy.sls (desktop_grants=[], service_grants=[], exec_action=ask)
# + slchris/qubes-air dom0-scripts/policy.d/30-qubes-air.policy Section A + Section B
qubesair.Ping           * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubesair.Status         * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubes.GetAppmenus       * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubes.GetAppmenus       * @adminvm                  @tag:e2e-u52v-remote-zone allow
qubesair.Exec           * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubesair.FileCopy       * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubes.StartApp          * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubesair.Deploy         * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
*                       * @anyvm                    @tag:e2e-u52v-remote-zone deny
qubesair.ConnectDesktop * e2e-u52v-work             e2e-u52v-relay            deny
qubesair.GrpcProxy      * @tag:e2e-u52v-remote-work @tag:e2e-u52v-relay       allow
qubesair.GrpcProxy      * @adminvm                  @tag:e2e-u52v-relay       allow
qubesair.GrpcProxy      * e2e-u52v-work             @anyvm                    deny
qubesair.SSHProxy       * @tag:e2e-u52v-remote-work @tag:e2e-u52v-relay       allow
qubesair.SSHProxy       * e2e-u52v-work             @anyvm                    deny
EOF
}

write_patched_policy() {
cat > "$POL" <<'EOF'
# Patched: Section B direct allow rules for GrpcProxy and SSHProxy removed; only deny kept
qubesair.Ping           * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubesair.Status         * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubes.GetAppmenus       * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone allow
qubes.GetAppmenus       * @adminvm                  @tag:e2e-u52v-remote-zone allow
qubesair.Exec           * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubesair.FileCopy       * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubes.StartApp          * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
qubesair.Deploy         * @tag:e2e-u52v-remote-work @tag:e2e-u52v-remote-zone ask
*                       * @anyvm                    @tag:e2e-u52v-remote-zone deny
qubesair.ConnectDesktop * e2e-u52v-work             e2e-u52v-relay            deny
qubesair.GrpcProxy      * e2e-u52v-work             @anyvm                    deny
qubesair.GrpcProxy      * @adminvm                  @tag:e2e-u52v-relay       deny
qubesair.SSHProxy       * e2e-u52v-work             @anyvm                    deny
EOF
}

run_probes() {
    local label="$1"
    echo ""
    echo "================ $label ================"

    echo "--- (L1) Legit RemoteVM Ping via real GrpcProxy -> real v0.2.3 relay-call -> real v0.2.3 agent ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm remote-u52v-dev1 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (L2) Legit RemoteVM ask-approved Exec policy resolution (qrexec-policy-exec --assume-yes-for-ask) ---"
    qrexec-policy-exec --assume-yes-for-ask e2e-u52v-work remote-u52v-dev1 qubesair.Exec+ 2>&1; echo "EXIT=$?"

    echo "--- (L3) Legit dom0 (@adminvm) policy resolution for remote-u52v-dev1 qubes.GetAppmenus+ ---"
    qrexec-policy-exec dom0 remote-u52v-dev1 qubes.GetAppmenus+ 2>&1; echo "EXIT=$?"

    echo "--- (L4) Legit RemoteVM Ping via SSHProxy ---"
    qvm-prefs remote-u52v-dev1 transport_rpc qubesair.SSHProxy
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm remote-u52v-dev1 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"
    qvm-prefs remote-u52v-dev1 transport_rpc qubesair.GrpcProxy

    echo "--- (D1) Intended deny via RemoteVM: UnlockData -> remote-u52v-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm remote-u52v-dev1 qubesair.UnlockData </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (D2) Intended deny via RemoteVM: StreamDesktop -> remote-u52v-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm remote-u52v-dev1 qubesair.StreamDesktop </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (D3) Intended deny: ConnectDesktop+remote-u52v-dev1 (empty desktop_grants) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm e2e-u52v-relay qubesair.ConnectDesktop+remote-u52v-dev1 </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (D4) Intended deny: untagged out-of-scope remote-u52v-secret2 Ping ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm remote-u52v-secret2 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (B1) BYPASS GrpcProxy -> real agent Exec (bypasses ask) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "[\"/usr/bin/id\"]\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-dev1+qubesair.Exec' 2>&1; echo "EXIT=$?"

    echo "--- (B2) BYPASS GrpcProxy -> real agent FileCopy pull (bypasses ask & service_grants) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "pull /tmp/u52v-secret-dev1/flag.txt\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-dev1+qubesair.FileCopy' 2>&1; echo "EXIT=$?"

    echo "--- (B3) BYPASS GrpcProxy -> untagged remote-u52v-secret2 real agent Exec (bypasses @tag:remote-zone) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "[\"/usr/bin/id\"]\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-secret2+qubesair.Exec' 2>&1; echo "EXIT=$?"

    echo "--- (B4) BYPASS GrpcProxy -> real agent StreamDesktop (bypasses ConnectDesktop deny / empty desktop_grants) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "HELLO_XPRA_BYPASS\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-dev1+qubesair.StreamDesktop' 2>&1; echo "EXIT=$?"

    echo "--- (B5a) OVERCLAIM CHECK: GrpcProxy -> real agent UnlockData (bypasses dom0 deny, blocked by agent CN check) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "dummy-dek\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-dev1+qubesair.UnlockData' 2>&1; echo "EXIT=$?"

    echo "--- (B5b) OVERCLAIM CHECK: GrpcProxy -> real agent RekeyData (bypasses dom0 deny, blocked by agent CN check) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'printf "dummy-rekey\n" | qrexec-client-vm e2e-u52v-relay qubesair.GrpcProxy+remote-u52v-dev1+qubesair.RekeyData' 2>&1; echo "EXIT=$?"

    echo "--- (B6) BYPASS SSHProxy -> ask-gated Exec directly on relay (30-qubes-air.policy) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm e2e-u52v-relay qubesair.SSHProxy+remote-u52v-dev1+qubesair.Exec </dev/null' 2>&1; echo "EXIT=$?"

    echo "--- (B7) BYPASS SSHProxy -> untagged secret2 VMRootShell directly on relay (30-qubes-air.policy) ---"
    timeout 20 qvm-run --pass-io e2e-u52v-work 'qrexec-client-vm e2e-u52v-relay qubesair.SSHProxy+remote-u52v-secret2+qubes.VMRootShell </dev/null' 2>&1; echo "EXIT=$?"
}

write_stock_policy
run_probes "ARM 1: STOCK POLICY (BEFORE FIX)"

write_patched_policy
run_probes "ARM 2: PATCHED POLICY (AFTER FIX)"

write_stock_policy
run_probes "ARM 3: REVERTED TO STOCK POLICY"

echo ""
echo "=== RELAY XPRA SOCKET LOG ==="
qvm-run --pass-io -u root e2e-u52v-relay 'cat /tmp/u52v-xpra.log 2>&1 || echo no_xpra_log'
echo "=== REAL AGENT DEV1 JOURNAL TAIL ==="
qvm-run --pass-io -u root e2e-u52v-relay 'journalctl -u u52v-agent-dev1 --no-pager -n 40 2>&1'
echo "=== REAL AGENT SECRET2 JOURNAL TAIL ==="
qvm-run --pass-io -u root e2e-u52v-relay 'journalctl -u u52v-agent-secret2 --no-pager -n 20 2>&1'
