import io, sys, tarfile
src, vm, out = sys.argv[1], sys.argv[2], sys.argv[3]
def sym(t, name, target):
    ti = tarfile.TarInfo(name); ti.type = tarfile.SYMTYPE; ti.linkname = target
    t.addfile(ti)
def reg(t, name, data):
    ti = tarfile.TarInfo(name); ti.size = len(data); ti.mode = 0o644
    t.addfile(ti, io.BytesIO(data))
def copy(t, names):
    with tarfile.open(src, ignore_zeros=True) as s:
        for m in s:
            if m.name in names:
                t.addfile(m, s.extractfile(m))
meta = {"backup-header", "backup-header.hmac", "qubes.xml.000.enc"}
with tarfile.open(out + "/marker-step1.tar", "w", format=tarfile.GNU_FORMAT) as t:
    sym(t, "backup-header", ".")
    reg(t, "backup-header/marker-from-step-1.txt", b"written by the archive in step 1\n")
    sym(t, "backup-header/backup-header.verified", "my-file.txt")
    copy(t, meta)
    sym(t, vm, ".")
    reg(t, vm + "/marker-from-step-7.txt", b"written by the archive in step 7\n")
with tarfile.open(out + "/plain.tar", "w", format=tarfile.GNU_FORMAT) as t:
    copy(t, meta)
print("built")
