set -e
T=$(mktemp -d /tmp/tc-r01.XXXX)
git -C /srv/qubes-lab/tracker archive 99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99 proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md | tar x -C "$T"
cd "$T/proofs/QubesOS__qubes-issues__11369-xen-mitigations"
echo "=== README pin lines"; grep -n -i -E 'pinned|same pCPU|shared pCPU|one pCPU|pCPU [0-9]' README.md | head -12
cd logs
echo "=== CMD1"
echo "$ grep -H -o -E 'XCR0=0x[0-9a-f]+|GRAND_YMM=[0-9]+/[0-9]+|correct=[0-9]+/[0-9]+|bps=[0-9.]+' bare-metal-b/arm3-eager0-covert-slot50.log bare-metal-b/arm3-eager0-passive-avx2.log bare-metal-b/arm3-eager0-passive-sha512.log"
grep -H -o -E 'XCR0=0x[0-9a-f]+|GRAND_YMM=[0-9]+/[0-9]+|correct=[0-9]+/[0-9]+|bps=[0-9.]+' bare-metal-b/arm3-eager0-covert-slot50.log bare-metal-b/arm3-eager0-passive-avx2.log bare-metal-b/arm3-eager0-passive-sha512.log
echo "=== CMD3"
echo "$ grep -H -o 'Support for HVM VMs: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/boote-eager-fpu0-overhead.log nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log nested-nonfam6/nf6-arm2-eager-fpu1-v3-meta.log"
grep -H -o 'Support for HVM VMs: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/boote-eager-fpu0-overhead.log nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log nested-nonfam6/nf6-arm2-eager-fpu1-v3-meta.log
echo "=== CMD-LOCK"
echo "$ grep -H -o 'yield_lock_1t_ns=[0-9.]* yield_lock_4t_ns=[0-9.]*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log"
grep -H -o 'yield_lock_1t_ns=[0-9.]* yield_lock_4t_ns=[0-9.]*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
echo "=== CMD-LOCK-OTHER"
echo "$ grep -H -o 'Other: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log"
grep -H -o 'Other: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
cd /; rm -rf "$T"
