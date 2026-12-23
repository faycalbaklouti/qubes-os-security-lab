import os
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))
QUBESADMIN_SITE = "<lanes>/qubeswave/ref/tracker/work/EXP-U7/shipped/fedora-44-xfce/usr/lib/python3.14/site-packages"

def find_vchan_inc(base):
    for root, _, files in os.walk(f"{base}/qubes-core-vchan-xen"):
        if "libvchan.h" in files and "windows" not in root:
            return root
    raise RuntimeError("libvchan.h not found")

def run_single_tree(rel):
    base = f"<lanes>/qubeswave/trees/{rel}"
    print(f"================ {rel.upper()} VERIFICATION ================")

    qdir = f"{base}/qubes-core-qrexec/libqrexec"
    vinc = find_vchan_inc(base)
    bin_out = f"{WORK}/bin_01_qrexec_find_{rel}"
    cc_cmd = [
        "gcc", "-O1", "-g", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
        f"-I{qdir}", f"-I{vinc}",
        f"{WORK}/test_01_qrexec_find.c",
        f"{qdir}/exec.c",
        f"{qdir}/buffer.c",
        f"{qdir}/log.c",
        f"{qdir}/unix-server.c",
        f"{qdir}/ioall.c",
        f"{qdir}/toml.c",
        f"{qdir}/replace.c",
        "-o", bin_out,
    ]
    r_cc = subprocess.run(cc_cmd, capture_output=True, text=True)
    if r_cc.returncode != 0:
        print("CC FAILED:", r_cc.stderr)
        sys.exit(1)
    warn_lines = [l for l in r_cc.stderr.splitlines() if l.strip()]
    print(f"[{rel}] ASan/UBSan libqrexec compile: rc={r_cc.returncode} warning_lines={len(warn_lines)}")

    pypath = ":".join([
        f"{WORK}/_dist_info/{rel}",
        f"{base}/qubes-core-admin",
        f"{base}/qubes-core-qrexec",
        f"{base}/qubes-desktop-linux-common",
        QUBESADMIN_SITE,
    ])
    r_py = subprocess.run(
        ["python3", "-B", f"{WORK}/test_01_child.py", rel, base, bin_out],
        env={**os.environ, "PYTHONPATH": pypath, "PYTHONDONTWRITEBYTECODE": "1"},
        capture_output=True, text=True,
    )
    print(r_py.stdout, end="")
    if r_py.returncode != 0:
        print("STDERR:", r_py.stderr)
        sys.exit(r_py.returncode)

if __name__ == "__main__":
    for rel in ("r44", "r43"):
        run_single_tree(rel)
