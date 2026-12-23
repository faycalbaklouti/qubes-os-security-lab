import os
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))

for rel in ("r44", "r43"):
    base = f"<lanes>/qubeswave/trees/{rel}"
    print(f"================ {rel.upper()} VERIFICATION ================")
    pypath = ":".join([
        f"{WORK}/_dist_info/{rel}",
        f"{base}/qubes-core-admin",
        f"{base}/qubes-core-qrexec",
        f"{base}/qubes-desktop-linux-common",
    ])
    r = subprocess.run(
        ["python3", "-B", f"{WORK}/test_05_child.py", rel, base],
        env={**os.environ, "PYTHONPATH": pypath, "PYTHONDONTWRITEBYTECODE": "1"},
        capture_output=True, text=True,
    )
    print(r.stdout, end="")
    if r.returncode != 0:
        print("STDERR:", r.stderr)
        sys.exit(r.returncode)
