import os
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))

for rel in ("r44", "r43"):
    base = f"<lanes>/qubeswave/trees/{rel}"
    print(f"================ {rel.upper()} VERIFICATION ================")
    bin_qdb = f"{WORK}/bin_10_qdb_limits_{rel}"
    r_cc = subprocess.run([
        "gcc", "-O1", "-g", "-Wall", "-Wextra",
        "-fsanitize=address,undefined",
        f"-I{base}/qubes-core-qubesdb/include",
        f"{WORK}/test_10_qdb_limits.c",
        "-o", bin_qdb,
    ], capture_output=True, text=True)
    if r_cc.returncode != 0:
        print("CC FAILED:", r_cc.stderr)
        sys.exit(1)
    r_lim = subprocess.run([bin_qdb], capture_output=True, text=True, check=True)
    print(f"[{rel}] {r_lim.stdout.strip()}")

    pypath = f"{base}/qubes-core-agent-linux"
    r_py = subprocess.run(
        ["unshare", "-n", "python3", "-B", f"{WORK}/test_10_inner.py", rel],
        env={**os.environ, "PYTHONPATH": pypath, "PYTHONDONTWRITEBYTECODE": "1"},
        capture_output=True, text=True,
    )
    print(r_py.stdout, end="")
    if r_py.returncode != 0:
        print("STDERR:", r_py.stderr)
        sys.exit(r_py.returncode)
