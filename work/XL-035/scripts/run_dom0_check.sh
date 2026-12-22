#!/bin/bash
set -euo pipefail

MODE=${1:-0}
TIDX=${2:-1}
ITERS=${3:-100}
PEER_KIND=${4:-pv64}

rm -f /var/log/xen/console/guest-xl035-peer.log /var/log/xen/console/guest-xl035-share.log

if [ "$PEER_KIND" = "hvm64" ]; then
cat > /tmp/xl035-peer.cfg <<'EOF'
name="xl035-peer"
type="hvm"
vcpus=1
cpus="3"
memory=128
firmware_override="/opt/xtf/tests/xenoprof-peer/test-hvm64-xenoprof-peer"
on_reboot="destroy"
on_crash="destroy"
EOF
else
cat > /tmp/xl035-peer.cfg <<'EOF'
name="xl035-peer"
type="pv"
vcpus=1
cpus="3"
memory=64
kernel="/opt/xtf/tests/xenoprof-peer/test-pv64-xenoprof-peer"
on_reboot="destroy"
on_crash="destroy"
EOF
fi

xl create -p /tmp/xl035-peer.cfg
PEER_ID=$(xl domid xl035-peer)
echo "Created xl035-peer ($PEER_KIND) domid=$PEER_ID on pCPU 3"

cat > /tmp/xl035-share.cfg <<EOF
name="xl035-share"
type="pv"
vcpus=1
cpus="2"
memory=64
kernel="/opt/xtf/tests/xenoprof-share/test-pv64-xenoprof-share"
extra="peer=$PEER_ID mode=$MODE tidx=$TIDX iters=$ITERS"
on_reboot="destroy"
on_crash="destroy"
EOF

xl unpause xl035-peer
xl create -F /tmp/xl035-share.cfg || true

for _ in $(seq 1 30); do
    if ! xl list xl035-peer >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done
xl destroy xl035-peer >/dev/null 2>&1 || true

echo "=== guest-xl035-share.log ==="
cat /var/log/xen/console/guest-xl035-share.log 2>&1 || true
echo "=== guest-xl035-peer.log ==="
cat /var/log/xen/console/guest-xl035-peer.log 2>&1 || true
