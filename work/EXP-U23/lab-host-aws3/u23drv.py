#!/usr/bin/python3
"""EXP-U23 driver, runs inside a source qube.

Reads one JSON request per line from stdin, makes the call through the real
qrexec path (qrexec-client-vm -> dom0 policy -> qubesd) and writes one JSON
result per line: {"rc": exit code, "o": base64 stdout, "e": stderr tail}.
Request: {"t": target, "s": service, "a": argument, "p": base64 payload,
"to": timeout seconds}.
"""
import base64
import json
import subprocess
import sys

for line in sys.stdin:
    req = json.loads(line)
    payload = base64.b64decode(req.get("p", ""))
    service = req["s"] + ("+" + req["a"] if req.get("a") else "")
    try:
        r = subprocess.run(
            ["qrexec-client-vm", "--", req["t"], service],
            input=payload,
            capture_output=True,
            timeout=req.get("to", 20),
            check=False,
        )
        out = {
            "rc": r.returncode,
            "o": base64.b64encode(r.stdout).decode(),
            "e": r.stderr.decode(errors="replace")[-400:],
        }
    except subprocess.TimeoutExpired as ex:
        out = {
            "rc": -9,
            "o": base64.b64encode(ex.stdout or b"").decode(),
            "e": "timeout",
        }
    sys.stdout.write(json.dumps(out) + "\n")
    sys.stdout.flush()
