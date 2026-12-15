#!/usr/bin/env python3
# Emit a dom0 script in which qube <qube> writes <blob> onto its own private (xvdb) or volatile (xvdc) volume.
#   mkplant.py <blob> <qube> <private|volatile> > script.sh
import base64
import gzip
import os
import sys

blob, qube, vol = sys.argv[1:4]
data = open(blob, "rb").read()
name = os.path.basename(blob)
dev = {"private": "/dev/xvdb", "volatile": "/dev/xvdc"}[vol]
payload = base64.b64encode(gzip.compress(data, 9)).decode()
size = len(data)
if vol == "private":
    inner = (f"sync; fsfreeze -f /rw; dd if=/tmp/{name} of={dev} bs=1M conv=notrunc,fsync oflag=direct status=none "
             f"&& echo WROTE {name} {dev}; head -c {size} {dev} | sha256sum; "
             "(sleep 2; echo o > /proc/sysrq-trigger) >/dev/null 2>&1 & :")
else:
    inner = (f"swapoff -a; dd if=/tmp/{name} of={dev} bs=1M conv=notrunc,fsync oflag=direct status=none "
             f"&& echo WROTE {name} {dev}; head -c {size} {dev} | sha256sum")
print(f"""mkdir -p /root/u25/blobs
echo '{payload}' | base64 -d | gunzip > /root/u25/blobs/{name}
echo "## plant {name} into {qube}:{vol} ({dev}) at $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum /root/u25/blobs/{name}
timeout 300 qvm-run -p -u root {qube} 'cat > /tmp/{name}' < /root/u25/blobs/{name}
timeout 300 qvm-run -p -u root {qube} '{inner}'
echo "plant rc=$?"
""")
