#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-r44}"
OUT="/root/out-x44-0219-03-${TAG}"
rm -rf "$OUT"
mkdir -p "$OUT" /run/xen-hotplug /var/run/xen

echo "=== Host/Env ($TAG) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|virt_caps|build_id|cc_compiler)'

gcc -O2 -g -Wall -Wextra -o /root/xl027n_cdrom_uaf /root/xl027n_cdrom_uaf.c \
    -lxenlight -lxentoollog

if [ "$TAG" = "r44" ]; then
    if [ ! -f /usr/src/xen-4.22.0/tools/libs/light-asan/libxenlight.so.4.22 ]; then
        rm -rf /usr/src/xen-4.22.0/tools/libs/light-asan
        cp -a /usr/src/xen-4.22.0/tools/libs/light /usr/src/xen-4.22.0/tools/libs/light-asan
        rm -f /usr/src/xen-4.22.0/tools/libs/light-asan/*.opic \
              /usr/src/xen-4.22.0/tools/libs/light-asan/libxenlight.so*
        make -C /usr/src/xen-4.22.0/tools/libs/light-asan -j4 \
            APPEND_CFLAGS="-fsanitize=address -fno-omit-frame-pointer -g" \
            APPEND_LDFLAGS="-fsanitize=address" \
            libxenlight.so >"$OUT/asan-build.log" 2>&1
    fi
    gcc -O1 -g -fsanitize=address -fno-omit-frame-pointer -Wall -Wextra \
        -o /root/xl027n_cdrom_uaf_asan /root/xl027n_cdrom_uaf.c \
        -L/usr/src/xen-4.22.0/tools/libs/light-asan \
        -Wl,-rpath,/usr/src/xen-4.22.0/tools/libs/light-asan \
        -lxenlight -lxentoollog
fi

dd if=/dev/zero of=/root/cd1.iso bs=1M count=2 status=none
dd if=/dev/zero of=/root/cd2.iso bs=1M count=2 status=none

LOOP_ROOT=""
LOOP_CD1=""
LOOP_CD2=""
QMP_PID=""

cleanup_case() {
    if [ -n "$QMP_PID" ]; then
        kill -9 "$QMP_PID" 2>/dev/null || true
        QMP_PID=""
    fi
    xl destroy xl027n-cd-hvm 2>/dev/null || true
    xl destroy xl027n-cd-stub 2>/dev/null || true
    pkill -9 -f '[q]emu-system-i386.*xl027n-cd-hvm' 2>/dev/null || true
}

cleanup_all() {
    cleanup_case
    [ -n "$LOOP_CD2" ] && losetup -d "$LOOP_CD2" 2>/dev/null || true
    [ -n "$LOOP_CD1" ] && losetup -d "$LOOP_CD1" 2>/dev/null || true
    [ -n "$LOOP_ROOT" ] && losetup -d "$LOOP_ROOT" 2>/dev/null || true
}
trap cleanup_all EXIT

losetup -D 2>/dev/null || true
LOOP_ROOT=$(losetup -f --show /root/pvguest.img)
LOOP_CD1=$(losetup -f --show /root/cd1.iso)
LOOP_CD2=$(losetup -f --show /root/cd2.iso)

cat >/root/xl027n-cd-hvm.cfg <<'CFG'
name="xl027n-cd-hvm"
type="hvm"
vcpus=1
memory=128
firmware_override="/opt/xtf/tests/xl027n-sr/test-hvm64-xl027n-sr"
on_reboot="destroy"
CFG

cat >/root/xl027n-cd-stub.cfg <<CFG
name="xl027n-cd-stub"
type="pv"
vcpus=1
memory=256
kernel="/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk="/boot/initrd.img-6.12.122+deb13-amd64"
extra="console=hvc0 root=/dev/xvda ro init=/xl027n-init"
disk=[
    "format=raw,vdev=xvda,access=ro,backendtype=phy,target=${LOOP_ROOT}",
    "format=raw,vdev=xvdd,devtype=cdrom,access=ro,backendtype=phy,target=${LOOP_CD1}"
]
on_reboot="destroy"
CFG

setup_pair() {
    local hold_cdrom="$1"
    local qmp_mode="$2"
    local label="$3"

    cleanup_case
    rm -f /var/log/xen/console/guest-xl027n-cd-stub.log
    xl create -p -e /root/xl027n-cd-hvm.cfg
    xl create -e /root/xl027n-cd-stub.cfg
    HVM_DOMID=$(xl domid xl027n-cd-hvm)
    STUB_DOMID=$(xl domid xl027n-cd-stub)

    for _ in $(seq 1 80); do
        if grep -q "XL027N-PV-READY" /var/log/xen/console/guest-xl027n-cd-stub.log 2>/dev/null; then
            break
        fi
        sleep 0.25
    done
    for _ in $(seq 1 40); do
        [ "$(xenstore-read "/local/domain/0/backend/vbd/$STUB_DOMID/51760/state" 2>/dev/null || true)" = "4" ] && break
        sleep 0.25
    done

    if [ "$hold_cdrom" = "yes" ]; then
        xenstore-write "/local/domain/$STUB_DOMID/data/cmd" "nohup python3 -c 'import time; f=open(\"/dev/xvdd\",\"rb\"); time.sleep(120)' >/tmp/hold.log 2>&1 </dev/null &"
        xenstore-write "/local/domain/$STUB_DOMID/data/seq" "1"
        for _ in $(seq 1 40); do
            [ "$(xenstore-read "/local/domain/$STUB_DOMID/data/done" 2>/dev/null || true)" = "1:0" ] && break
            sleep 0.2
        done
        sleep 0.5
    fi

    pkill -9 -f '[q]emu-system-i386.*xl027n-cd-hvm' 2>/dev/null || true
    sleep 0.2
    xenstore-write "/local/domain/$HVM_DOMID/image/device-model-domid" "$STUB_DOMID"

    if [ "$qmp_mode" != "none" ]; then
        python3 /root/qmp_stubdom.py "/var/run/xen/qmp-libxl-${HVM_DOMID}" 51760 "$qmp_mode" 37.0 \
            >"$OUT/qmp-${label}.log" 2>&1 &
        QMP_PID=$!
        for _ in $(seq 1 30); do
            grep -q "QMP_READY" "$OUT/qmp-${label}.log" 2>/dev/null && break
            sleep 0.1
        done
    fi
    echo "setup_pair($label): hvm=$HVM_DOMID stub=$STUB_DOMID vbd_state=$(xenstore-read "/local/domain/0/backend/vbd/$STUB_DOMID/51760/state" 2>/dev/null || true)"
}

if [ "$TAG" = "r43" ]; then
    echo "=== r43 parity check (stubdom cdrom-insert rejected) ==="
    setup_pair no none r43-check
    /root/xl027n_cdrom_uaf "$HVM_DOMID" xvdd "$LOOP_CD2" 2 \
        >"$OUT/r43-stdout.log" 2>"$OUT/r43-stderr.log" || true
    cat "$OUT/r43-stdout.log"
    grep -E "cdrom-insert doesn't work|libxl_cdrom_insert|complete" "$OUT/r43-stderr.log" || true
    cleanup_case
    exit 0
fi

export ASAN_OPTIONS="detect_leaks=0:halt_on_error=1:abort_on_error=0:print_stacktrace=1"

echo "=== Normal-use check (r44 stubdom CD-ROM media change under ASan) ==="
setup_pair no normal normal
set +e
/root/xl027n_cdrom_uaf_asan "$HVM_DOMID" xvdd "$LOOP_CD2" 3 \
    >"$OUT/normal-stdout.log" 2>"$OUT/normal-stderr.log"
RC=$?
set -e
echo "normal exit=$RC"
cat "$OUT/normal-stdout.log"
cat "$OUT/qmp-normal.log"
grep -E 'AddressSanitizer|ERROR:|complete' "$OUT/normal-stderr.log" | tail -n 15 || true
cleanup_case

echo "=== Variant (b): QMP disconnect after remove-fd (3 ASan runs + 3 stock uninstrumented runs) ==="
for run in 1 2 3; do
    echo "--- Variant (b) ASan Run $run ---"
    setup_pair yes qmp-disconnect "asan-qmp-run${run}"
    set +e
    /root/xl027n_cdrom_uaf_asan "$HVM_DOMID" xvdd "$LOOP_CD2" 12 \
        >"$OUT/asan-qmp-run${run}-stdout.log" 2>"$OUT/asan-qmp-run${run}-stderr.log"
    RC=$?
    set -e
    echo "Run $run ASan exit=$RC"
    cat "$OUT/asan-qmp-run${run}-stdout.log"
    grep -E 'Error happened with the QMP connection|AddressSanitizer|READ of size|WRITE of size|freed by thread|previously allocated|SUMMARY: AddressSanitizer|#[0-9]+ ' "$OUT/asan-qmp-run${run}-stderr.log" | head -n 45 || true
    cleanup_case
done

for run in 1 2 3; do
    echo "--- Variant (b) Stock Uninstrumented Run $run ---"
    setup_pair yes qmp-disconnect "stock-qmp-run${run}"
    set +e
    /root/xl027n_cdrom_uaf "$HVM_DOMID" xvdd "$LOOP_CD2" 12 \
        >"$OUT/stock-qmp-run${run}-stdout.log" 2>"$OUT/stock-qmp-run${run}-stderr.log"
    RC=$?
    set -e
    echo "Run $run stock exit=$RC (134=SIGABRT, 139=SIGSEGV)"
    cat "$OUT/stock-qmp-run${run}-stdout.log"
    grep -E 'Error happened with the QMP connection|Assertion|ao->magic|ao.*destroy|libxl_disk.c' "$OUT/stock-qmp-run${run}-stderr.log" | tail -n 20 || true
    cleanup_case
done

echo "=== Variant (a): 40 s cis->time timeout (3 ASan runs + 1 stock uninstrumented run) ==="
for run in 1 2 3; do
    echo "--- Variant (a) ASan Run $run ---"
    setup_pair yes timeout-40s "asan-t40-run${run}"
    set +e
    /root/xl027n_cdrom_uaf_asan "$HVM_DOMID" xvdd "$LOOP_CD2" 12 \
        >"$OUT/asan-t40-run${run}-stdout.log" 2>"$OUT/asan-t40-run${run}-stderr.log"
    RC=$?
    set -e
    echo "Run $run ASan exit=$RC"
    cat "$OUT/asan-t40-run${run}-stdout.log"
    grep -E 'cdrom insertion timed out|AddressSanitizer|READ of size|WRITE of size|freed by thread|previously allocated|SUMMARY: AddressSanitizer|#[0-9]+ ' "$OUT/asan-t40-run${run}-stderr.log" | head -n 45 || true
    cleanup_case
done

echo "--- Variant (a) Stock Uninstrumented Run 1 ---"
setup_pair yes timeout-40s "stock-t40-run1"
set +e
/root/xl027n_cdrom_uaf "$HVM_DOMID" xvdd "$LOOP_CD2" 12 \
    >"$OUT/stock-t40-run1-stdout.log" 2>"$OUT/stock-t40-run1-stderr.log"
RC=$?
set -e
echo "Stock t40 exit=$RC (134=SIGABRT, 139=SIGSEGV)"
cat "$OUT/stock-t40-run1-stdout.log"
grep -E 'cdrom insertion timed out|Assertion|ao->magic|ao.*destroy' "$OUT/stock-t40-run1-stderr.log" | tail -n 20 || true
cleanup_case
