#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/E2-shipped-release-uefi-offset4095
tr -d '\r' < $r/serial.log | sed -n "/EFI RAM map/,/BSP microcode/p" > $V/logs/E2-efi-ram-map.txt
cat $V/logs/E2-efi-ram-map.txt
python3 - $V/logs/E2-efi-ram-map.txt <<'PY'
import re, sys
regs=[]
for l in open(sys.argv[1]):
    m=re.search(r'\[([0-9a-f]+), ([0-9a-f]+)\] \((\w[\w ]*)\)', l)
    if m: regs.append((int(m.group(1),16), int(m.group(2),16), m.group(3)))
for i,(s,e,t) in enumerate(regs):
    if t!='usable': continue
    nxt = regs[i+1] if i+1 < len(regs) else None
    last = (e+1)//4096 - 1
    print("RAM [%#x,%#x] last mfn %#x; next %s" % (s, e, last, ("%s at %#x" % (nxt[2], nxt[0])) if nxt else "end of map"))
PY
