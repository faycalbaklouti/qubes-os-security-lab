import os
import shutil
import subprocess
import sys
import tempfile

WORK = os.path.dirname(os.path.abspath(__file__))

for rel in ("r44", "r43"):
    base = f"<lanes>/qubeswave/trees/{rel}"
    print(f"================ {rel.upper()} VERIFICATION ================")
    rpc_dir = f"{base}/qubes-core-agent-linux/qubes-rpc"
    qlib_dir = f"{base}/qubes-linux-utils/qrexec-lib"
    bin_out = f"{WORK}/bin_09_qfile_unpacker_{rel}"

    cc_cmd = [
        "gcc", "-O1", "-g", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
        "-Wl,--wrap=do_unpack_ext",
        f"-I{rpc_dir}", f"-I{qlib_dir}",
        f"{rpc_dir}/qfile-unpacker.c",
        f"{rpc_dir}/gui-fatal.c",
        f"{qlib_dir}/unpack.c",
        f"{qlib_dir}/ioall.c",
        f"{qlib_dir}/crc32.c",
        f"{qlib_dir}/unicode.c",
        f"{qlib_dir}/parse-integer.c",
        f"{qlib_dir}/copy-file.c",
        f"{WORK}/test_09_wrap.c",
        "-o", bin_out,
    ]
    r_cc = subprocess.run(cc_cmd, capture_output=True, text=True)
    if r_cc.returncode != 0:
        print("CC FAILED:", r_cc.stderr)
        sys.exit(1)
    warn_lines = [l for l in r_cc.stderr.splitlines() if l.strip()]
    print(f"[{rel}] ASan/UBSan qfile-unpacker compile: rc={r_cc.returncode} warning_lines={len(warn_lines)}")

    scratch = tempfile.mkdtemp(prefix=f"mnt09_{rel}_", dir=WORK)
    try:
        r_run = subprocess.run(
            ["unshare", "-m", "python3", "-B", f"{WORK}/test_09_inner.py", rel, bin_out, scratch],
            env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1", "ASAN_OPTIONS": "detect_leaks=0"},
            capture_output=True, text=True,
        )
        print(r_run.stdout, end="")
        if r_run.returncode != 0:
            print("STDERR:", r_run.stderr)
            sys.exit(r_run.returncode)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
