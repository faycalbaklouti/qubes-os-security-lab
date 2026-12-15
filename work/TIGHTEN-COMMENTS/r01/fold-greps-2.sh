set -e
T=$(mktemp -d /tmp/tc-r01b.XXXX)
git -C /srv/qubes-lab/tracker archive 99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99 proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs | tar x -C "$T"
cd "$T/proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs"
echo "=== full timing lines"
grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/boote-eager-fpu0-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
echo "=== vendor"
echo "$ grep -H -o 'CPU Vendor: [A-Za-z]*, Family [0-9]* ([0-9a-fx]*)' nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log"
grep -H -o 'CPU Vendor: [A-Za-z]*, Family [0-9]* ([0-9a-fx]*)' nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log || true
grep -H -o 'CPU Vendor: .\{0,60\}' nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log | head -4
echo "=== timing range grep"
echo "$ grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log"
grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
cd /; rm -rf "$T"
