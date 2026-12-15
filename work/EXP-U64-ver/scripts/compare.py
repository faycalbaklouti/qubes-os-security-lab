#!/usr/bin/env python3
import re, sys, pathlib
R = pathlib.Path(sys.argv[1])
names = ["A", "A-probe", "A-rsmod", "B", "B-bbmod", "B-probe", "C", "C-bbmod", "C-probe"]
pcr = {}
for n in names:
    d = {}
    for line in (R / n / "pcrs.txt").read_text().split("\n"):
        m = re.match(r"PCR-sha256-(\d+)=([0-9A-F]{64})$", line.strip())
        if m:
            d[int(m.group(1))] = m.group(2)
    assert len(d) == 24, (n, len(d))
    pcr[n] = d
pairs = [("A", "A-probe"), ("A", "A-rsmod"), ("B", "B-bbmod"), ("B", "B-probe"), ("C", "C-bbmod"), ("C", "C-probe")]
print("pair | PCRs that differ (0..23) | PCR2 base -> variant | PCR4 base -> variant")
for a, b in pairs:
    diff = [i for i in range(24) if pcr[a][i] != pcr[b][i]]
    print(f"{a} vs {b} | {diff} | {pcr[a][2][:16]} -> {pcr[b][2][:16]} | {pcr[a][4][:16]} -> {pcr[b][4][:16]}")
print()
for n in names:
    s = (R / n / "serial.log").read_bytes().decode("latin-1").replace("\r", "")
    lines = [l for l in s.split("\n") if re.search(r"TPM: Write digest|Initializing CRTM|CRTM initialized|does not have a file hash|Couldn't measure|failed to measure|Run img|Booting from CBFS|U64-VER|Booting from Hard Disk|metadata hash|Booting from COREBOOT|FW_MAIN|Slot [AB]|recovery", l)]
    print(f"== {n} ({len(s)} bytes serial)")
    seen = set()
    for l in lines:
        k = l.strip()
        if k in seen:
            continue
        seen.add(k)
        print("   " + k[:150])
