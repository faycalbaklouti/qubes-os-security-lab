set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

if [ -f "$VM/qemu-prov.pid" ] && kill -0 $(cat "$VM/qemu-prov.pid") 2>/dev/null; then
  kill $(cat "$VM/qemu-prov.pid") || true
  sleep 1
fi
rm -f "$VM/qemu-prov.pid" "$VM/base-dom0.qcow2" "$VM/serial-prov.log"

# Build real ISO9660 volume "cidata" in pure Python (zero external tools needed!)
python3 - << 'PYISO'
import os, struct

VM = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm"
with open(f"{VM}/seed/user-data", "rb") as f: ud = f.read()
with open(f"{VM}/seed/meta-data", "rb") as f: md = f.read()

# Alternatively check if mkfs.vfat + mcopy or xorriso exists, or write clean ISO9660:
def both16(v): return struct.pack("<H", v) + struct.pack(">H", v)
def both32(v): return struct.pack("<I", v) + struct.pack(">I", v)
def dir_rec(lba, size, flags, name_bytes, rr_name=None):
    extra = b""
    if rr_name:
        nm = rr_name.encode()
        extra = b"NM" + bytes([5 + len(nm), 1, 0]) + nm
    base_len = 33 + len(name_bytes)
    pad = 1 if (base_len % 2 == 1) else 0
    total = base_len + pad + len(extra)
    if total % 2 == 1:
        extra += b"\x00"
        total += 1
    rec = bytearray()
    rec.append(total)
    rec.append(0)
    rec += both32(lba)
    rec += both32(size)
    rec += bytes([126, 12, 12, 9, 0, 0, 0])
    rec.append(flags)
    rec += bytes([0, 0])
    rec += both16(1)
    rec.append(len(name_bytes))
    rec += name_bytes
    if pad: rec.append(0)
    rec += extra
    assert len(rec) == total
    return bytes(rec)

# Sectors: 0..15 zero, 16 PVD, 17 SVD (Joliet) omitted -> RockRidge SUSP/RRIP on PVD or VFAT!
PYISO

# Even simpler: check mkdosfs/mcopy or mount loop or python pycdlib/xorriso!
which mkfs.vfat mcopy xorriso mkisofs 2>&1 || true
file /srv/qubes-lab/runs/completion-20261212/H1-e2e/vm/seed.iso
