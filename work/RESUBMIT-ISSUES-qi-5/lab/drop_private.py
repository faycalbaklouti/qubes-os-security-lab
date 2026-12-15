import sys, tarfile
src, dst = sys.argv[1:3]
with tarfile.open(src, ignore_zeros=True) as old, tarfile.open(dst, "w", format=tarfile.GNU_FORMAT) as new:
    for m in old:
        if "/private.img." not in m.name:
            new.addfile(m, old.extractfile(m))
