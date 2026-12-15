import os, struct
for mod in ("firewall", "vm/mix/net", "api/admin"):
    base = "/usr/lib/python3.13/site-packages/qubes/"
    src = base + mod + ".py"
    d, n = os.path.split(src)
    pyc = os.path.join(d, "__pycache__", n[:-3] + ".cpython-313.pyc")
    h = open(pyc, "rb").read(16)
    flags, mtime, size = struct.unpack("<III", h[4:16])
    st = os.stat(src)
    print(mod, "pyc flags", flags, "pyc_mtime", mtime, "src_mtime", int(st.st_mtime), "pyc_size", size, "src_size", st.st_size, "MATCH" if (flags == 0 and mtime == int(st.st_mtime) and size == st.st_size) else "DIFF")
