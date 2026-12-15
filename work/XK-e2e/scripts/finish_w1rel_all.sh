set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1"

grep -n -A 15 "struct xen_hypfs_direntry" "$LANE/wt-xen/xen/include/public/hypfs.h"

# Fix struct hypfs_entry_hdr size in hypfs_race.c (type u8, encoding u8, pad u16, content_len u32, max_write_len u32 = 12 bytes!)
python3 - << 'PYH'
p = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/scripts/tests/hypfs_race.c"
t = open(p).read()
old = """struct hypfs_entry_hdr {
    uint16_t type;
    uint16_t encoding;
    uint32_t size;
    uint32_t max_write_len;
    uint16_t flags;
    uint16_t pad;
};"""
new = """struct hypfs_entry_hdr {
    uint8_t type;
    uint8_t encoding;
    uint16_t pad;
    uint32_t size;
    uint32_t max_write_len;
};"""
if old in t: open(p, "w").write(t.replace(old, new, 1))
PYH
gcc -Wall -Wextra -Werror -O2 -pthread "$LANE/scripts/tests/hypfs_race.c" -o "$LANE/scripts/tests/hypfs_race"
cat "$LANE/scripts/tests/hypfs_race" | $SSH "cat > /root/e2e/tests/hypfs_race && chmod +x /root/e2e/tests/hypfs_race"

# Build XTF xke2e-mtrr-save test (programs hvmloader's exact var[0]=0xf0000000 UC & var[1]=0xf8000000 UC,
# waits across xl save/restore via XenStore signal, and verifies guest rdmsr(0x200..0x20f) post-restore!)
mkdir -p "$LANE/xtf/tests/xke2e-mtrr-save"
cat << 'EOF' > "$LANE/xtf/tests/xke2e-mtrr-save/Makefile"
include $(ROOT)/build/common.mk

NAME      := xke2e-mtrr-save
CATEGORY  := special
TEST-ENVS := hvm64

obj-perenv += main.o

include $(ROOT)/build/gen.mk
EOF

cat << 'EOF' > "$LANE/xtf/tests/xke2e-mtrr-save/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e HVM variable-range MTRR save/restore";

static inline uint64_t xk_rdtsc(void) { uint32_t lo, hi; asm volatile("rdtsc" : "=a"(lo), "=d"(hi)); return ((uint64_t)hi << 32) | lo; }

void test_main(void)
{
    /* Program distinct variable-range MTRRs matching hvmloader (var0: 0xf0000000 128M UC, var1: 0xf8000000 64M UC, var2..7: 0) */
    uint64_t cap = rdmsr(0xfe);
    unsigned int vcnt = cap & 0xff;
    wrmsr(0x2ff, 0x006); /* disable MTRRs while programming */
    wrmsr(0x200, 0x00000000f0000000ULL);
    wrmsr(0x201, 0x0000007ff8000800ULL);
    wrmsr(0x202, 0x00000000f8000000ULL);
    wrmsr(0x203, 0x0000007ffc000800ULL);
    for ( unsigned int i = 2; i < vcnt; i++ )
    {
        wrmsr(0x200 + i * 2,     0);
        wrmsr(0x200 + i * 2 + 1, 0);
    }
    wrmsr(0x2ff, 0xc06); /* enable fixed + variable MTRRs, default WB */

    printk("PRE-SAVE guest MSRs (vcnt=%u):\n", vcnt);
    for ( unsigned int i = 0; i < vcnt; i++ )
        printk("  var[%u] base=0x%016"PRIx64" mask=0x%016"PRIx64"\n",
               i, rdmsr(0x200 + i * 2), rdmsr(0x200 + i * 2 + 1));

    /* Set CMOS scratch byte 0x3f = 0x5a; dom0 clears it or we wait ~4s across xl save/restore! */
    /* Better: use xenbus_init + xenstore, or simply poll RTC seconds advancing >= 3 ticks after save/restore! */
    /* Even simpler & 100% deterministic: poll HVM_PARAM_CALLBACK_IRQ or port 0x70/0x71 CMOS RAM index 0x34!
       Wait: CMOS RAM is saved/restored too, whereas XenStore ring survives save/restore, OR dom0 pauses/saves while we spin
       until var[1] changes OR 400,000,000 TSC cycles after a 3-second delay! Wait: during xl save -> xl restore, guest vCPUs are
       PAUSED, while wallclock / Xen system_time JUMPS forward by >= 1.5 seconds across save+restore! */
    /* Check shared_info wc_sec / vcpu_time_info system_time jump! Or just spin 5 seconds of wall time via hypervisor system_time:
       dom0 saves at t=1s, restores at t=2s, and at t=4s guest re-reads MSRs! */
    uint64_t t0 = xk_rdtsc();
    /* 2.7 GHz * 5 seconds = 13.5e9 cycles of guest execution (while paused during save/restore, guest doesn't burn cycles, so 4s of guest spin gives dom0 plenty of time to save & restore!) */
    while ( xk_rdtsc() - t0 < 2700000000ULL * 4ULL )
        asm volatile ("pause");

    printk("POST-RESTORE guest MSRs:\n");
    unsigned int bad = 0;
    for ( unsigned int i = 0; i < vcnt; i++ )
    {
        uint64_t b = rdmsr(0x200 + i * 2);
        uint64_t m = rdmsr(0x200 + i * 2 + 1);
        printk("  var[%u] base=0x%016"PRIx64" mask=0x%016"PRIx64"\n", i, b, m);
        uint64_t exp_b = (i == 0) ? 0x00000000f0000000ULL : (i == 1) ? 0x00000000f8000000ULL : 0ULL;
        uint64_t exp_m = (i == 0) ? 0x0000007ff8000800ULL : (i == 1) ? 0x0000007ffc000800ULL : 0ULL;
        if ( b != exp_b || m != exp_m )
            bad++;
    }

    if ( bad )
        xtf_failure("Fail: %u variable MTRR range(s) corrupted across save/restore\n", bad);
    else
        xtf_success("Success: all %u variable MTRR ranges preserved across save/restore\n", vcnt);
}
EOF
make -C "$LANE/xtf" -j6 >/dev/null
tar -C "$LANE/xtf" -cf - tests/xke2e-mtrr-save | $SSH "tar -C /root/e2e/xtf -xf -"

echo "=== [1] Stock xen-hypfs-path-buffer (clean 12-byte header) ==="
$SSH "/root/e2e/tests/hypfs_race 100000 || true" | tee "$LANE/proof/xen-hypfs-path-buffer-1/stock-race.log"

echo "=== [2] Stock xen-hvm-mtrr-save (both dom0 xen-hvmctx AND guest rdmsr across xl save/restore!) ==="
$SSH 'bash -s' << 'MTRR2' > "$LANE/proof/xen-hvm-mtrr-save-1/stock-e2e.log" 2>&1
set -euo pipefail
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-mtrr-save/test-hvm64-xke2e-mtrr-save.cfg > /tmp/mtrr-xtf.cfg
echo 'vga = "none"' >> /tmp/mtrr-xtf.cfg
echo 'nographic = 1' >> /tmp/mtrr-xtf.cfg
echo 'serial = "file:/tmp/mtrr-xtf-serial.log"' >> /tmp/mtrr-xtf.cfg
rm -f /tmp/mtrr-xtf-serial.log /tmp/mtrr-xtf.chk
xl create /tmp/mtrr-xtf.cfg
D=$(xl domid test-hvm64-xke2e-mtrr-save)
sleep 1
echo "--- PRE-SAVE xen-hvmctx ---"
xen-hvmctx "$D" | grep -A 10 "MTRR:"
xl save "$D" /tmp/mtrr-xtf.chk
xl restore /tmp/mtrr-xtf.chk
D2=$(xl domid test-hvm64-xke2e-mtrr-save)
echo "--- POST-RESTORE xen-hvmctx ---"
xen-hvmctx "$D2" | grep -A 10 "MTRR:"
for i in $(seq 1 20); do
  xl list | grep -q "test-hvm64-xke2e-mtrr-save" || break
  sleep 0.5
done
echo "--- Guest serial output (PRE-SAVE & POST-RESTORE rdmsr) ---"
cat /tmp/mtrr-xtf-serial.log
rm -f /tmp/mtrr-xtf.chk
MTRR2
cat "$LANE/proof/xen-hvm-mtrr-save-1/stock-e2e.log"

echo "=== [3] xen-libxl-qmp-early-reply (with vga=none + 'info status' regression) ==="
$SSH 'bash -s' << 'QMP2' > "$LANE/proof/xen-libxl-qmp-early-reply-1/e2e-qmp.log" 2>&1
set -euo pipefail
cat << 'CFG' > /tmp/hvm-qmp2.cfg
name = "hvm-qmp-test"
type = "hvm"
vcpus = 2
memory = 256
vga = "none"
nographic = 1
serial = "pty"
CFG
xl destroy hvm-qmp-test 2>/dev/null || true
xl create /tmp/hvm-qmp2.cfg
DOMID=$(xl domid hvm-qmp-test)
SOCK="/var/run/xen/qmp-libxl-${DOMID}"
[ -S "$SOCK" ] || SOCK="/run/xen/qmp-libxl-${DOMID}"

echo "--- Baseline real QEMU QMP check (stock xl) ---"
xl qemu-monitor-command "$DOMID" "info status"

mv "$SOCK" "${SOCK}.real"

echo "--- Case 1 (early_caps) with STOCK libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_caps >/tmp/qmp_srv1.log 2>&1 &
SPID=$!
sleep 0.4
set +e
xl -v qemu-monitor-command "$DOMID" "info status"
RC_STOCK_1=$?
set -e
wait $SPID || true
echo "STOCK early_caps exit_code=$RC_STOCK_1 (134 = SIGABRT)"

echo "--- Case 2 (early_dup) with STOCK libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_dup >/tmp/qmp_srv2.log 2>&1 &
SPID=$!
sleep 0.4
set +e
xl -v qemu-monitor-command "$DOMID" "info status"
RC_STOCK_2=$?
set -e
wait $SPID || true
echo "STOCK early_dup exit_code=$RC_STOCK_2"

echo "--- Case 1 (early_caps) with PATCHED libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_caps >/tmp/qmp_srv3.log 2>&1 &
SPID=$!
sleep 0.4
set +e
LD_LIBRARY_PATH=/root/e2e/patched-tools xl -v qemu-monitor-command "$DOMID" "info status"
RC_PATCH_1=$?
set -e
wait $SPID || true
echo "PATCHED early_caps exit_code=$RC_PATCH_1"

echo "--- Case 2 (early_dup) with PATCHED libxenlight.so ---"
python3 /root/e2e/tests/qmp_early_server.py "$SOCK" early_dup >/tmp/qmp_srv4.log 2>&1 &
SPID=$!
sleep 0.4
set +e
LD_LIBRARY_PATH=/root/e2e/patched-tools xl -v qemu-monitor-command "$DOMID" "info status"
RC_PATCH_2=$?
set -e
wait $SPID || true
echo "PATCHED early_dup exit_code=$RC_PATCH_2"

mv "${SOCK}.real" "$SOCK"

echo "--- Normal-use regression with PATCHED libxenlight.so against real QEMU ---"
LD_LIBRARY_PATH=/root/e2e/patched-tools xl qemu-monitor-command "$DOMID" "info status"
LD_LIBRARY_PATH=/root/e2e/patched-tools xl qemu-monitor-command "$DOMID" "info version"
LD_LIBRARY_PATH=/root/e2e/patched-tools xl save "$DOMID" /tmp/qmp-reg.chk
LD_LIBRARY_PATH=/root/e2e/patched-tools xl restore /tmp/qmp-reg.chk
DOMID2=$(LD_LIBRARY_PATH=/root/e2e/patched-tools xl domid hvm-qmp-test)
LD_LIBRARY_PATH=/root/e2e/patched-tools xl qemu-monitor-command "$DOMID2" "info status"
LD_LIBRARY_PATH=/root/e2e/patched-tools xl destroy "$DOMID2"
rm -f /tmp/qmp-reg.chk
QMP2
cat "$LANE/proof/xen-libxl-qmp-early-reply-1/e2e-qmp.log"
