#!/usr/bin/env python3
# Push a host file into a lab's dom0 over hvc1 in safe base64 chunks:
#   push-file.py <lab> <host-path> <dom0-path>
import base64, subprocess, sys, os

lab, src, dst = sys.argv[1:4]
data = open(src, "rb").read()
b64 = base64.b64encode(data).decode()
d0 = "/srv/qubes-lab/runs/EXP-U25-ver/bin/d0.py"

# Split into 48KB chunks so each d0.py invocation stays fast and bounded
chunk_size = 48000
chunks = [b64[i:i+chunk_size] for i in range(0, len(b64), chunk_size)]
cmd = f"mkdir -p $(dirname '{dst}') && rm -f '{dst}.b64'\n"
r = subprocess.run([d0, lab, "60", "-"], input=cmd, text=True, capture_output=True)
if r.returncode != 0:
    sys.stderr.write(f"init failed: {r.stdout}\n{r.stderr}\n"); sys.exit(1)

for idx, ch in enumerate(chunks):
    lines = [ch[j:j+76] for j in range(0, len(ch), 76)]
    body = "cat >> '{dst}.b64' <<'__B64EOF__'\n" + "\n".join(lines) + "\n__B64EOF__\n"
    body = body.replace("{dst}", dst)
    r = subprocess.run([d0, lab, "120", "-"], input=body, text=True, capture_output=True)
    if r.returncode != 0:
        sys.stderr.write(f"chunk {idx} failed: {r.stdout}\n{r.stderr}\n"); sys.exit(1)

fin = f"base64 -d '{dst}.b64' > '{dst}' && rm -f '{dst}.b64' && sha256sum '{dst}'\n"
r = subprocess.run([d0, lab, "60", "-"], input=fin, text=True, capture_output=True)
print(r.stdout.strip())
sys.exit(r.returncode)
