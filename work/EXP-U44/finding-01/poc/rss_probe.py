#!/usr/bin/python3
import glob
import os
import sys
import time

out_path = sys.argv[1]
duration = float(sys.argv[2]) if len(sys.argv) > 2 else 6.0
end = time.monotonic() + duration
max_hwm = 0
max_rss = 0
samples = []
while time.monotonic() < end:
    for p in glob.glob("/proc/[0-9]*/cmdline"):
        try:
            cmd = open(p, "rb").read()
            if b"qctap-" in cmd:
                pid = p.split("/")[2]
                st = open(f"/proc/{pid}/status", "r", encoding="utf-8").read()
                hwm = rss = 0
                for line in st.splitlines():
                    if line.startswith("VmHWM:"):
                        hwm = int(line.split()[1])
                    elif line.startswith("VmRSS:"):
                        rss = int(line.split()[1])
                if hwm > max_hwm:
                    max_hwm = hwm
                if rss > max_rss:
                    max_rss = rss
                samples.append((pid, cmd.replace(b"\x00", b" ").decode(errors="replace").strip(), hwm, rss))
        except OSError:
            pass
    time.sleep(0.02)

with open(out_path, "w", encoding="utf-8") as fh:
    fh.write(f"MAX_VMHWM_KB={max_hwm}\nMAX_VMRSS_KB={max_rss}\nSAMPLES={len(samples)}\n")
    for s in samples[-10:]:
        fh.write(f"  pid={s[0]} cmd={s[1]!r} VmHWM={s[2]}kB VmRSS={s[3]}kB\n")
