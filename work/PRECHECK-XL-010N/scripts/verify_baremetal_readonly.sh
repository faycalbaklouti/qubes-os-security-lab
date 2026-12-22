#!/usr/bin/env bash
set -euo pipefail

TMPBIN="/srv/lanes/XL-010N/work/xen-4.19.6-perf2bm.bin"
trap 'rm -f "$TMPBIN"' EXIT

for host in perf2bm perf3bm amd1bm; do
    echo "============================================================"
    echo "=== BARE-METAL READ-ONLY CHECK: $host ==="
    echo "============================================================"
    ssh -o BatchMode=yes -o ConnectTimeout=15 "$host" "
        set -euo pipefail
        date -u +'%Y-%m-%dT%H:%M:%SZ'
        hostname
        cat /proc/sys/kernel/random/boot_id
        echo -n 'ksm_run='; cat /sys/kernel/mm/ksm/run
        rpm -q xen-hypervisor
        sha256sum /boot/xen-*.gz /boot/xen-*.config 2>/dev/null || true
        xl info | grep -E 'xen_version|xen_major|xen_minor|xen_extra|xen_caps|virt_caps|xen_commandline|cc_compiler|build_id'
    " < /dev/null
done

echo "============================================================"
echo "=== SHIPPED FEDORA 41 /boot/xen-4.19.6.gz BYTE DISASSEMBLY (perf2bm) ==="
echo "============================================================"
ssh -o BatchMode=yes perf2bm "gzip -dc /boot/xen-4.19.6.gz" < /dev/null > "$TMPBIN"
sha256sum "$TMPBIN"
python3 - "$TMPBIN" <<'PY'
import sys, subprocess

path = sys.argv[1]
data = open(path, "rb").read()
needle = bytes.fromhex(
    "83fe04"
    "74"
)
hits = []
start = 0
while True:
    idx = data.find(bytes.fromhex("48b8000000000080ffff48b9ffffffffff07ffff"), start)
    if idx == -1:
        break
    window = data[idx - 16 : idx + 64]
    if b"\x89\xf0\x48\x89\x94\xc3" in window:
        hits.append(idx)
    start = idx + 1

print(f"Matched set_debugreg breakpoint_addr_ok + indexed store pattern hits: {[hex(h) for h in hits]}")
for h in hits:
    s = max(0, h - 16)
    e = min(len(data), h + 48)
    print(f"--- objdump raw slice [{hex(s)}, {hex(e)}) ---")
    out = subprocess.check_output([
        "objdump", "-b", "binary", "-m", "i386:x86-64",
        f"--start-address={hex(s)}", f"--stop-address={hex(e)}",
        "-D", path
    ], text=True)
    print(out)
PY
