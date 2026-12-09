#!/usr/bin/env python3
"""Self-contained dom0 recorder for Trace 43 (.txt + asciinema v2 .cast)."""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

BASE_NAME = "43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea"
TXT_PATH = Path("/var/tmp/t43") / f"{BASE_NAME}.txt"
CAST_PATH = Path("/var/tmp/t43") / f"{BASE_NAME}.cast"
ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")

t0 = time.monotonic()
start_epoch = int(time.time())
events = [[0.0, "o", "\r\n"]]
txt_lines = []

proc = subprocess.Popen(
    ["bash", "/var/tmp/t43/run_trace_43.sh"],
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
    text=True,
    bufsize=1,
)

for raw in proc.stdout:
    line = ANSI_RE.sub("", raw.rstrip("\r\n"))
    if "\r" in line:
        line = line.split("\r")[-1]
    if line.startswith("please wait..."):
        continue
    dt = round(time.monotonic() - t0, 4)
    txt_lines.append(line)
    events.append([dt, "o", line + "\r\n"])
    print(line, flush=True)

rc = proc.wait()
if rc != 0:
    print(f"ERROR: run_trace_43.sh exited with rc={rc}", file=sys.stderr)
    sys.exit(rc)

TXT_PATH.write_text("\n".join(txt_lines) + "\n", encoding="utf-8")
with CAST_PATH.open("w", encoding="utf-8") as cf:
    cf.write(
        json.dumps(
            {
                "version": 2,
                "width": 140,
                "height": 44,
                "timestamp": start_epoch,
                "title": BASE_NAME,
            }
        )
        + "\n"
    )
    for ev in events:
        cf.write(json.dumps(ev) + "\n")

print(f"DOM0_RECORDED_OK txt={TXT_PATH.stat().st_size} cast={CAST_PATH.stat().st_size}", flush=True)
