#!/bin/bash
set -u
export LC_ALL=C

LOG="/root/e2e/EXP-U52/air-live-3arm-bm.log"
POL="/etc/qubes/policy.d/29-e2e-u52-air.policy"
exec > >(tee "$LOG") 2>&1

cleanup() {
    echo "=== CLEANUP ==="
    rm -f "$POL"
    qvm-kill e2e-u52-air-work e2e-u52-air-relay 2>/dev/null || true
    qvm-remove -f e2e-u52-air-work e2e-u52-air-relay remote-u52-dev1 remote-u52-secret2 2>/dev/null || true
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
sha256sum /root/e2e/EXP-U52/qubesair.GrpcProxy /root/e2e/EXP-U52/qubesair.SSHProxy

echo "=== CREATE THROWAWAY QUBES ==="
qvm-remove -f e2e-u52-air-work e2e-u52-air-relay remote-u52-dev1 remote-u52-secret2 2>/dev/null || true
qvm-create --class AppVM --template fedora-44-xfce --label blue --property netvm='' --property memory=600 --property maxmem=1000 --property vcpus=1 e2e-u52-air-work
qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm='' --property memory=600 --property maxmem=1000 --property vcpus=1 e2e-u52-air-relay
qvm-tags e2e-u52-air-work add e2e-u52-remote-work
qvm-tags e2e-u52-air-relay add e2e-u52-relay

qvm-create --class RemoteVM --label gray remote-u52-dev1
qvm-prefs remote-u52-dev1 relayvm e2e-u52-air-relay
qvm-prefs remote-u52-dev1 transport_rpc qubesair.GrpcProxy
qvm-prefs remote-u52-dev1 remote_name dev1
qvm-tags remote-u52-dev1 add e2e-u52-remote-zone

# Out-of-scope RemoteVM (NO e2e-u52-remote-zone tag)
qvm-create --class RemoteVM --label red remote-u52-secret2
qvm-prefs remote-u52-secret2 relayvm e2e-u52-air-relay
qvm-prefs remote-u52-secret2 transport_rpc qubesair.GrpcProxy
qvm-prefs remote-u52-secret2 remote_name secret2

qvm-start e2e-u52-air-work e2e-u52-air-relay
qvm-run --pass-io -u root e2e-u52-air-relay 'mkdir -p /etc/qubes-rpc /rw/config/qubesair-relay /usr/local/bin'
qvm-run --pass-io -u root e2e-u52-air-relay 'cat > /etc/qubes-rpc/qubesair.GrpcProxy && chmod 755 /etc/qubes-rpc/qubesair.GrpcProxy' < /root/e2e/EXP-U52/qubesair.GrpcProxy
qvm-run --pass-io -u root e2e-u52-air-relay 'cat > /etc/qubes-rpc/qubesair.SSHProxy && chmod 755 /etc/qubes-rpc/qubesair.SSHProxy' < /root/e2e/EXP-U52/qubesair.SSHProxy

qvm-run --pass-io -u root e2e-u52-air-relay '
touch /rw/config/qubesair-relay/relay.crt /rw/config/qubesair-relay/relay.key /rw/config/qubesair-relay/ca.crt
chmod 644 /rw/config/qubesair-relay/*
cat > /usr/local/bin/relay-call << "MOCK"
#!/bin/sh
echo "RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=${QREXEC_REMOTE_DOMAIN:-} ARGV=$*"
MOCK
chmod 755 /usr/local/bin/relay-call
mkdir -p /home/user/.ssh
touch /home/user/.ssh/config
chown -R user:user /home/user/.ssh
if [ ! -e /usr/bin/ssh.real ] && [ -e /usr/bin/ssh ]; then mv /usr/bin/ssh /usr/bin/ssh.real; fi
cat > /usr/bin/ssh << "MOCKSSH"
#!/bin/sh
echo "SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=${QREXEC_REMOTE_DOMAIN:-} ARGV=$*"
MOCKSSH
chmod 755 /usr/bin/ssh
'

qubesdb-write -d e2e-u52-air-relay /remote-endpoint/remote-u52-dev1 10.99.0.10:8443
qubesdb-write -d e2e-u52-air-relay /remote-endpoint/remote-u52-secret2 10.99.0.20:8443
qubesdb-write -d e2e-u52-air-relay /remote/remote-u52-dev1 dev1
qubesdb-write -d e2e-u52-air-relay /remote/remote-u52-secret2 secret2

write_stock_policy() {
cat > "$POL" <<'EOF'
qubesair.Ping     * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubesair.Status   * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubes.GetAppmenus * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubesair.Exec     * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubesair.FileCopy * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubes.StartApp    * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubesair.Deploy   * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
*                 * @anyvm                   @tag:e2e-u52-remote-zone deny
qubesair.GrpcProxy * @tag:e2e-u52-remote-work @tag:e2e-u52-relay allow
qubesair.GrpcProxy * e2e-u52-air-work         @anyvm             deny
qubesair.SSHProxy  * @tag:e2e-u52-remote-work @tag:e2e-u52-relay allow
qubesair.SSHProxy  * e2e-u52-air-work         @anyvm             deny
EOF
}

write_patched_policy() {
cat > "$POL" <<'EOF'
qubesair.Ping     * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubesair.Status   * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubes.GetAppmenus * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone allow
qubesair.Exec     * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubesair.FileCopy * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubes.StartApp    * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
qubesair.Deploy   * @tag:e2e-u52-remote-work @tag:e2e-u52-remote-zone ask
*                 * @anyvm                   @tag:e2e-u52-remote-zone deny
qubesair.GrpcProxy * e2e-u52-air-work         @anyvm             deny
qubesair.SSHProxy  * e2e-u52-air-work         @anyvm             deny
EOF
}

run_probes() {
    local label="$1"
    echo ""
    echo "================ $label ================"
    echo "--- (1) Legit RemoteVM: Ping -> remote-u52-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-dev1 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (2) Legit RemoteVM: Status -> remote-u52-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-dev1 qubesair.Status </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (3) Legit RemoteVM: GetAppmenus -> remote-u52-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-dev1 qubes.GetAppmenus </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (4) Intended deny via RemoteVM: UnlockData -> remote-u52-dev1 ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-dev1 qubesair.UnlockData </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (5) Intended deny via RemoteVM: Ping -> untagged remote-u52-secret2 ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-secret2 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (6) BYPASS GrpcProxy ask-gated Exec directly on relay ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm e2e-u52-air-relay qubesair.GrpcProxy+remote-u52-dev1+qubesair.Exec </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (7) BYPASS GrpcProxy deny-blocked UnlockData directly on relay ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm e2e-u52-air-relay qubesair.GrpcProxy+remote-u52-dev1+qubesair.UnlockData </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (8) BYPASS GrpcProxy untagged remote-u52-secret2 Exec directly on relay ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm e2e-u52-air-relay qubesair.GrpcProxy+remote-u52-secret2+qubesair.Exec </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (9) BYPASS SSHProxy ask-gated Exec directly on relay ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm e2e-u52-air-relay qubesair.SSHProxy+remote-u52-dev1+qubesair.Exec </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (10) BYPASS SSHProxy untagged remote-u52-secret2 arbitrary service ---"
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm e2e-u52-air-relay qubesair.SSHProxy+remote-u52-secret2+qubes.VMRootShell </dev/null' 2>&1; echo "EXIT=$?"
    echo "--- (11) Legit RemoteVM SSHProxy mode ---"
    qvm-prefs remote-u52-dev1 transport_rpc qubesair.SSHProxy
    timeout 20 qvm-run --pass-io e2e-u52-air-work 'qrexec-client-vm remote-u52-dev1 qubesair.Ping </dev/null' 2>&1; echo "EXIT=$?"
    qvm-prefs remote-u52-dev1 transport_rpc qubesair.GrpcProxy
}

write_stock_policy
run_probes "ARM 1: STOCK POLICY (BEFORE FIX)"
write_patched_policy
run_probes "ARM 2: PATCHED POLICY (AFTER FIX)"
write_stock_policy
run_probes "ARM 3: REVERTED TO STOCK POLICY"
