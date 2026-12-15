#!/usr/bin/env python3
"""Scratch: how GNU tar 1.35 treats the member names and member types that
reach build_safe_remote_tar_extract_script(). Not part of any patch."""
import io
import os
import shutil
import subprocess
import tarfile
import tempfile

BASE = tempfile.mkdtemp(prefix="qoh-exp-", dir=os.path.dirname(os.path.abspath(__file__)))


def make_archive(name, members):
    """members: list of (name, type, data_or_linkname)."""
    path = os.path.join(BASE, name)
    with tarfile.open(path, "w:gz", format=tarfile.GNU_FORMAT) as tf:
        for mname, mtype, extra in members:
            ti = tarfile.TarInfo(mname)
            ti.mode = 0o644
            if mtype == "dir":
                ti.type = tarfile.DIRTYPE
                ti.mode = 0o755
                tf.addfile(ti)
            elif mtype == "file":
                data = (extra or "x\n").encode()
                ti.size = len(data)
                tf.addfile(ti, io.BytesIO(data))
            elif mtype == "sym":
                ti.type = tarfile.SYMTYPE
                ti.linkname = extra
                tf.addfile(ti)
            elif mtype == "hard":
                ti.type = tarfile.LNKTYPE
                ti.linkname = extra
                tf.addfile(ti)
            elif mtype == "fifo":
                ti.type = tarfile.FIFOTYPE
                tf.addfile(ti)
    return path


def run(cmd):
    r = subprocess.run(["bash", "-c", cmd], capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


def extract(archive, args):
    dest = tempfile.mkdtemp(prefix="dest-", dir=BASE)
    rc, out, err = run(f"tar xzf {archive} -C {dest} {args}")
    found = sorted(os.path.relpath(os.path.join(dp, f), dest)
                   for dp, dns, fns in os.walk(dest) for f in fns + dns)
    return rc, err.replace("\n", " | "), found


a = make_archive("mixed.tgz", [
    ("payload/", "dir", None),
    ("payload/init.sls", "file", "ok: {}\n"),
    ("./", "dir", None),
    ("./.bashrc", "file", "echo spilled\n"),
    ("../escape.txt", "file", "up\n"),
    ("top.sls", "file", "base: {}\n"),
    ("pa*", "file", "literal star\n"),
    ("\\056", "file", "literal backslash name\n"),
    ("-x", "file", "dash\n"),
])
print("listing:", run(f"tar tvzf {a} | cut -c1 | tr -d '\\n'"))
for label, args in [
    ("no member (stock)", ""),
    ("-- payload", "-- payload"),
    ("-- ''", "-- ''"),
    ("-- .", "-- ."),
    ("-- ..", "-- .."),
    ("-- 'pa*' (default wildcards?)", "-- 'pa*'"),
    ("--no-wildcards -- 'pa*'", "--no-wildcards -- 'pa*'"),
    ("-- '\\056' (default unquote)", "-- '\\056'"),
    ("--no-unquote -- '\\056'", "--no-unquote -- '\\056'"),
    ("-x without --", "-x"),
    ("-- -x", "-- -x"),
]:
    print(f"{label:34s}", extract(a, args))

# Stock symlink check vs a long listing (SIGPIPE under pipefail).
links = [("payload/", "dir", None), ("payload/l", "sym", "../../etc")]
long_members = links + [(f"payload/f{i:06d}", "file", "") for i in range(200000)]
big = make_archive("symlink-then-200k.tgz", long_members)
stock_check = (
    "set -euo pipefail\n"
    f"if tar tvzf {big} | cut -c1 | grep -q '^l'; then echo REFUSED; exit 1; fi\n"
    "echo CHECK-PASSED\n"
)
print("stock check, symlink + 200k members:", [run(stock_check)[:2] for _ in range(5)])
small = make_archive("symlink-only.tgz", links)
print("stock check, symlink only:", run(stock_check.replace(big, small))[:2])

# Member types as tar tv prints them.
for kind, extra in [("sym", "../x"), ("hard", "payload/a"), ("fifo", None)]:
    p = make_archive(f"type-{kind}.tgz", [("payload/", "dir", None), ("payload/a", "file", ""),
                                          ("payload/b", kind, extra)])
    print(kind, run(f"tar tvzf {p} | cut -c1 | tr -d '\\n'")[1])

shutil.rmtree(BASE)
