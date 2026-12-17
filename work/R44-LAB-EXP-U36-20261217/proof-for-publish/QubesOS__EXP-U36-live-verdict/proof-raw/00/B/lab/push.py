#!/usr/bin/env python3
import base64
import subprocess
import sys

lab, src, dst = sys.argv[1:4]
data = base64.encodebytes(open(src, "rb").read()).decode()
cmd = f"mkdir -p $(dirname {dst}) && base64 -d > {dst} <<'B64EOF'\n{data}B64EOF\nsha256sum {dst}"
r = subprocess.run(["/srv/e2e/u36v/bin/dom0-exec-locked.sh", lab, cmd, "60"], capture_output=True, text=True)
print(r.stdout, end="")
print(r.stderr, end="", file=sys.stderr)
sys.exit(r.returncode)
