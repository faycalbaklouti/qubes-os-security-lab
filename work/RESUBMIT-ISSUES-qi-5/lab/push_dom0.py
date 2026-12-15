#!/usr/bin/env python3
import base64
import subprocess
import sys

EXEC = "/srv/qubes-lab/scripts/dom0-exec-locked.sh"


def dom0(cmd, timeout=40):
    r = subprocess.run([EXEC, cmd, str(timeout)], capture_output=True, text=True, timeout=timeout + 60)
    return r.returncode, (r.stdout + r.stderr).strip()


def push(local, remote):
    data = base64.b64encode(open(local, "rb").read()).decode()
    rc, out = dom0(f"mkdir -p $(dirname {remote}) && : > {remote}.b64")
    if rc != 0:
        sys.exit(f"mkdir failed: {out}")
    for i in range(0, len(data), 800):
        rc, out = dom0(f"printf %s {data[i:i + 800]} >> {remote}.b64")
        if rc != 0:
            sys.exit(f"chunk {i} failed: {out}")
    rc, out = dom0(f"base64 -d {remote}.b64 > {remote} && rm -f {remote}.b64 && sha256sum {remote}")
    print(out)
    return rc


if __name__ == "__main__":
    if sys.argv[1] == "push":
        sys.exit(push(sys.argv[2], sys.argv[3]))
    rc, out = dom0(sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 40)
    print(out)
    sys.exit(rc)
