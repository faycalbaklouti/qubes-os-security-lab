import sys, tarfile, io
src, vm, out = sys.argv[1], sys.argv[2], sys.argv[3]
def sym(t, name, target):
    ti = tarfile.TarInfo(name); ti.type = tarfile.SYMTYPE; ti.linkname = target
    t.addfile(ti)
def copy_members(t, names=None):
    with tarfile.open(src, ignore_zeros=True) as s:
        for m in s:
            if names is None or m.name in names:
                t.addfile(m, s.extractfile(m) if m.isfile() else None)
with tarfile.open(out + "/evil-rel.tar", "w", format=tarfile.GNU_FORMAT) as t:
    copy_members(t)
    sym(t, vm + "/private.img.000", "../victim.txt")
with tarfile.open(out + "/evil-abs.tar", "w", format=tarfile.GNU_FORMAT) as t:
    copy_members(t)
    sym(t, vm + "/private.img.000", "/work/t1/victim.txt")
with tarfile.open(out + "/evil-dot.tar", "w", format=tarfile.GNU_FORMAT) as t:
    copy_members(t, {"backup-header", "backup-header.hmac", "qubes.xml.000.enc"})
    sym(t, vm, ".")
    copy_members(t, {vm + "/private.img.000.enc", vm + "/private.img.001.enc"})
    sym(t, vm + "/private.img.part", "victim.txt")
with tarfile.open(out + "/evil-step1.tar", "w", format=tarfile.GNU_FORMAT) as t:
    sym(t, "backup-header", ".")
    sym(t, "backup-header/qubes.xml.000", "victim.txt")
    sym(t, "backup-header/backup-header.verified", "victim2.txt")
    copy_members(t)
print("built")
