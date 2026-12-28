#!/bin/bash
set -eu
iso=${1:?usage: make-stray-btrfs.sh Qubes-R4.3.2-x86_64.iso OUT.img}
out=${2:?usage: make-stray-btrfs.sh Qubes-R4.3.2-x86_64.iso OUT.img}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

read -r skip count < <(python3 - "$iso" <<'PY'
import struct, sys
f = open(sys.argv[1], "rb")
S = 2048
def rd(lba, n=S):
    f.seek(lba * S)
    return f.read(n)
pvd = rd(16)
root_lba, root_len = struct.unpack("<I", pvd[156 + 2:156 + 6])[0], struct.unpack("<I", pvd[156 + 10:156 + 14])[0]
def entries(lba, ln):
    data = b"".join(rd(lba + i) for i in range((ln + S - 1) // S))
    i = 0
    while i < ln:
        l = data[i]
        if l == 0:
            i = (i // S + 1) * S
            continue
        rec = data[i:i + l]
        name = rec[33:33 + rec[32]].decode("latin1").split(";")[0].lower()
        yield name, struct.unpack("<I", rec[2:6])[0], struct.unpack("<I", rec[10:14])[0]
        i += l
def find(lba, ln, name):
    return next((e for e in entries(lba, ln) if e[0] == name))
_, ilba, ilen = find(root_lba, root_len, "images")
_, slba, slen = find(ilba, ilen, "install.img")
print(slba * S, slen)
PY
)

mkdir -p "$work/tree/images/RHupdates" "$work/u" "$work/p"
dd if="$iso" of="$work/tree/images/install.img" bs=1M iflag=skip_bytes,count_bytes skip="$skip" count="$count" status=none
echo 'file from RHupdates' > "$work/tree/images/RHupdates/MARKER-from-RHupdates"
echo 'file from updates.img' > "$work/u/MARKER-from-updates.img"
echo 'file from product.img' > "$work/p/MARKER-from-product.img"
(cd "$work/u" && find . | cpio -o -H newc --quiet | gzip -1 > "$work/tree/images/updates.img")
(cd "$work/p" && find . | cpio -o -H newc --quiet | gzip -1 > "$work/tree/images/product.img")

rm -f "$out"
truncate -s 1500M "$out"
mkfs.btrfs -q -f -L QUBES-R4-3-2-X86-64 --rootdir "$work/tree" "$out"
blkid -o export "$out" | grep -E '^(TYPE|LABEL)='
