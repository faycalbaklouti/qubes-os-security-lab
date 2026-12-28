#!/bin/sh
# Part A evidence for the Qubes pin xeniface@7b8732c: in a free build (DBG == 0) the ASSERT()
# that wraps RevokeForeignAccess and UnmapForeignPages compiles out. It uses the real source and
# the real src/xeniface/assert.h; only the Windows system headers are stubbed (empty files, plus
# NT_SUCCESS), and __analysis_assume(x) is defined empty. Run it after the h1 case, which builds
# the three variants of GnttabStopSharing that the machine code check at the end needs.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
cd "$ROOT"
PIN=7b8732c
SRC=tests/build/partA/xeniface-$PIN
STUBS=tests/build/partA/stubs
EVID=tests/logs/partA
mkdir -p "$EVID"

rm -rf "$SRC" "$STUBS"
mkdir -p "$SRC" "$STUBS"
git -C repo-xeniface archive "$PIN" | tar -x -C "$SRC"
printf '#define NT_SUCCESS(Status) (((NTSTATUS)(Status)) >= 0)\n#define TRUE 1\n#define FALSE 0\n' > "$STUBS/ntddk.h"
for h in ntifs.h ntstrsafe.h wmilib.h windef.h intrin.h; do : > "$STUBS/$h"; done

pre() {
    gcc -E -P $2 -I "$STUBS" -I "$SRC/src/xeniface" -I "$SRC/include" \
        "$SRC/src/xeniface/ioctl_gnttab.c" > "$EVID/$1.i"
}
pre dbg0-wdk "-DDBG=0 -D__analysis_assume(x)="
pre dbg-undefined-wdk "-UDBG -D__analysis_assume(x)="
pre dbg1 "-DDBG=1 -D__analysis_assume(x)= -DDbgRaiseAssertionFailure()=0 -D__annotation(...)="

echo "xeniface@$(git -C repo-xeniface rev-parse --short $PIN) ioctl_gnttab.c, preprocessed (gcc -E -P)"
for f in dbg0-wdk dbg-undefined-wdk dbg1; do
    printf '%-22s ->GnttabRevokeForeignAccess( calls: %s   ->GnttabUnmapForeignPages( calls: %s\n' \
        "$f" "$(grep -c -- '->GnttabRevokeForeignAccess(' "$EVID/$f.i")" \
        "$(grep -c -- '->GnttabUnmapForeignPages(' "$EVID/$f.i")"
done
echo
echo "--- GnttabStopSharing loop, DBG=0 (free build)"
awk '/^GnttabStopSharing\(/{p=1} p&&/for \(ULONG Page/{print; getline; print; getline; print; exit}' "$EVID/dbg0-wdk.i"
echo "--- GnttabStopSharing loop, DBG=1 (checked build)"
awk '/^GnttabStopSharing\(/{p=1} p&&/for \(ULONG Page/{print; getline; print | "cut -c1-260"; exit}' "$EVID/dbg1.i"
echo "--- IoctlGnttabMapForeignPages fail10, DBG=0"
awk '/MmUnmapIoSpace\(Context->KernelVa/{p=1} p{print | "cut -c1-200"} p&&/^fail9:/{exit}' "$EVID/dbg0-wdk.i"
echo "--- IoctlGnttabMapForeignPages fail10, DBG=1"
awk '/MmUnmapIoSpace\(Context->KernelVa/{p=1} p{print | "cut -c1-200"} p&&/^fail9:/{exit}' "$EVID/dbg1.i"

echo
echo "--- machine code of GnttabStopSharing (gcc -O2 -fno-inline): calls through the gnttab interface"
for l in pinned-7b8732c upstream-e2ae4b0 patched; do
    d=tests/build/h1_xeniface_stopsharing/$l
    [ -d "$d" ] || { echo "$d is missing: run the h1 case first" >&2; exit 1; }
    gcc -std=gnu11 -O2 -g0 -fno-inline -fno-ipa-sra -fno-ipa-cp -fno-sanitize=all -Wno-error -c \
        -I tests/shim -I tests/build/xenhdr -I "$d" tests/h1_xeniface_stopsharing.c -o "$d/h1_O2.o" 2> /dev/null
    objdump -d --no-show-raw-insn -M intel "$d/h1_O2.o" |
        awk '/<GnttabStopSharing[^>]*>:/{p=1} p{print} /^$/{if(p)exit}' > "$EVID/objdump-$l-GnttabStopSharing.txt"
    printf '%-18s instructions=%-3s indirect calls=%s\n' "$l" \
        "$(wc -l < "$EVID/objdump-$l-GnttabStopSharing.txt")" \
        "$(grep -ciE 'call +(r[a-z0-9]+$|qword ptr)' "$EVID/objdump-$l-GnttabStopSharing.txt")"
done
