#!/usr/bin/env python3
"""Build and run the qubesdb C and Python tests against QDB_REPO."""
import os
import shutil
import subprocess
import sys
import sysconfig
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.environ.get("QDB_REPO", os.path.abspath(os.path.join(HERE, "../../../work/qubes-core-qubesdb")))
SAN = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
STRICT = ["-Wall", "-Wextra", "-Werror"]
failed = 0


def run(title, cmd, **kwargs):
    global failed
    proc = subprocess.run(cmd, text=True, capture_output=True, **kwargs)
    status = "PASS" if proc.returncode == 0 else "FAIL"
    failed += proc.returncode != 0
    print(f"{status} {title}")
    for line in (proc.stdout + proc.stderr).splitlines()[:12]:
        print(f"    {line}")


tmp = tempfile.mkdtemp(prefix="qdb_client_")
try:
    inc = os.path.join(tmp, "inc")
    os.makedirs(inc)
    shutil.copy(f"{REPO}/fuzz/libvchan.h", inc)
    common = ["gcc", "-O0", "-g", *STRICT, *SAN, f"-I{REPO}/include"]

    rm_bin = os.path.join(tmp, "rm_empty_path")
    subprocess.check_call([*common, "-Wno-sign-compare", "-Wno-unused-parameter",
                           f"-I{REPO}/daemon", f"-I{inc}",
                           f"{HERE}/test_rm_empty_path.c", f"{REPO}/daemon/db-cmds.c",
                           f"{REPO}/daemon/db-core.c", f"{REPO}/daemon/buffer.c",
                           "-o", rm_bin])
    run("qubesdb_remove() with an empty path", [rm_bin])

    eof_bin = os.path.join(tmp, "watch_eof")
    subprocess.check_call([*common, f"-I{REPO}/client", f"{HERE}/test_watch_eof.c",
                           "-o", eof_bin])
    run("qdb_read_watch() after daemon EOF", [eof_bin])

    so = os.path.join(tmp, "qubesdb.so")
    subprocess.check_call(["gcc", "-O1", "-g", "-shared", "-fPIC", "-Wall", "-Werror",
                           f"-I{REPO}/include", f"-I{sysconfig.get_path('include')}",
                           f"{REPO}/client/qdb-client.c", f"{REPO}/python/qubesdb.c",
                           "-o", so])
    run("python binding on a closed handle", [sys.executable, f"{HERE}/test_closed_handle.py", tmp])
finally:
    shutil.rmtree(tmp, ignore_errors=True)
print("failed:", failed)
sys.exit(1 if failed else 0)
