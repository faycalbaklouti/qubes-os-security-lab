import os
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))

for rel in ("r44", "r43"):
    base = f"<lanes>/qubeswave/trees/{rel}"
    script = f"{base}/qubes-core-agent-linux/network/vif-qubes-nat.sh"
    print(f"================ {rel.upper()} VERIFICATION ================")
    r_syn = subprocess.run(["/bin/bash", "-n", script], capture_output=True, text=True, check=True)
    r = subprocess.run(
        ["unshare", "-nm", "python3", "-B", f"{WORK}/test_11_inner.py", rel, script],
        env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"},
        capture_output=True, text=True,
    )
    print(r.stdout, end="")
    if r.returncode != 0:
        print("STDERR:", r.stderr)
        sys.exit(r.returncode)
