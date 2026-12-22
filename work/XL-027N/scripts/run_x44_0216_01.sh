#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-r44}"
OUT="/root/out-x44-0216-01-${TAG}"
mkdir -p "$OUT"

echo "=== Host/Env ($TAG) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|virt_caps|build_id|cc_compiler)'

make -C /opt/xtf -j4

gcc -O2 -g -Wall -Wextra -o /root/xl027n_soft_reset /root/xl027n_soft_reset.c \
    -lxenlight -lxentoollog -lxenstore

cleanup_domains() {
    for name in xl027n-hvm1 xl027n-hvm2 xl027n-stub1 xl027n-stub2 xl027n-hvm-norm; do
        xl destroy "$name" 2>/dev/null || true
    done
    pkill -9 -f 'qemu-system-i386.*xl027n-' 2>/dev/null || true
    rm -f /var/lib/xen/qemu-save.* /var/lib/xen/qemu-resume.*
}

trap cleanup_domains EXIT

cat >/root/xl027n-hvm1.cfg <<'EOF'
name="xl027n-hvm1"
type="hvm"
vcpus=1
memory=128
firmware_override="/opt/xtf/tests/xl027n-sr/test-hvm64-xl027n-sr"
on_reboot="destroy"
EOF

sed 's/xl027n-hvm1/xl027n-hvm2/' /root/xl027n-hvm1.cfg >/root/xl027n-hvm2.cfg
sed 's/xl027n-hvm1/xl027n-hvm-norm/' /root/xl027n-hvm1.cfg >/root/xl027n-hvm-norm.cfg

cat >/root/xl027n-stub1.cfg <<'EOF'
name="xl027n-stub1"
type="pv"
vcpus=1
memory=64
kernel="/opt/xtf/tests/xl027n-sr/test-pv64-xl027n-sr"
on_reboot="destroy"
EOF

sed 's/xl027n-stub1/xl027n-stub2/' /root/xl027n-stub1.cfg >/root/xl027n-stub2.cfg

echo "=== Normal-use check (HVM without stubdomain, qemu-save exists) ==="
cleanup_domains
xl create -p -e /root/xl027n-hvm-norm.cfg
NORM_DOMID=$(xl domid xl027n-hvm-norm)
echo "created xl027n-hvm-norm domid=$NORM_DOMID"
timeout 30 strace -e trace=close,openat,rename -o "$OUT/normal-strace.log" \
    /root/xl027n_soft_reset normal "$NORM_DOMID" \
    >"$OUT/normal-stdout.log" 2>"$OUT/normal-stderr.log" || true
sleep 1
echo "--- normal stdout ---"
cat "$OUT/normal-stdout.log"
echo "--- normal strace close(0) count ---"
grep -c 'close(0)' "$OUT/normal-strace.log" || true
grep -E 'qemu-save|close\(0\)' "$OUT/normal-strace.log" || true
echo "--- normal guest console ---"
cat "/var/log/xen/console/guest-xl027n-hvm-norm.log" 2>/dev/null || true
cleanup_domains

for run in 1 2 3; do
    echo "=== Repro Run $run ($TAG) ==="
    cleanup_domains
    rm -f /tmp/xl027n-victim.log /tmp/xl027n-reused.log

    xl create -p -e /root/xl027n-hvm1.cfg
    xl create -e /root/xl027n-stub1.cfg
    xl create -p -e /root/xl027n-hvm2.cfg
    xl create -e /root/xl027n-stub2.cfg

    D1=$(xl domid xl027n-hvm1)
    S1=$(xl domid xl027n-stub1)
    D2=$(xl domid xl027n-hvm2)
    S2=$(xl domid xl027n-stub2)
    echo "Run $run: hvm1=$D1 stub1=$S1 hvm2=$D2 stub2=$S2"

    xenstore-write "/local/domain/$D1/image/device-model-domid" "$S1"
    xenstore-write "/local/domain/$D2/image/device-model-domid" "$S2"
    rm -f "/var/lib/xen/qemu-save.$D1" "/var/lib/xen/qemu-save.$D2"

    timeout 30 strace -e trace=close,openat,rename,write -o "$OUT/repro-run${run}-strace.log" \
        /root/xl027n_soft_reset repro "$D1" "$D2" \
        >"$OUT/repro-run${run}-stdout.log" 2>"$OUT/repro-run${run}-stderr.log" || true

    echo "--- Run $run stdout ---"
    cat "$OUT/repro-run${run}-stdout.log"
    echo "--- Run $run decisive stderr ---"
    grep -E 'Need to suspend stubdomain|Suspending stubdomain|failed to suspend device model|failed to rename dm save file|domain_soft_reset|domcreate_complete' "$OUT/repro-run${run}-stderr.log" || true
    echo "--- Run $run decisive strace ---"
    grep -E 'qemu-save|close\(0\)|xl027n-victim|xl027n-reused' "$OUT/repro-run${run}-strace.log" || true
    echo "--- Run $run files ---"
    echo "victim.log: $(cat /tmp/xl027n-victim.log 2>/dev/null | tr '\n' '|')"
    echo "reused.log: $(cat /tmp/xl027n-reused.log 2>/dev/null | tr '\n' '|')"
    cleanup_domains
done
