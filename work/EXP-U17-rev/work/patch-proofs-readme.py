import json, sys
p = "/srv/qubes-lab/tracker/proofs/README.md"
rows = json.loads(sys.stdin.read())
lines = open(p, encoding="utf-8").read().splitlines()
out = []
replaced = 0
for line in lines:
    if "(QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md)" in line:
        out.append(rows["r1"])
        replaced += 1
    elif "(QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md)" in line:
        out.append(rows["r2"])
        replaced += 1
    else:
        out.append(line)
if replaced != 2:
    raise SystemExit(f"expected 2 replacements, got {replaced}")
open(p, "w", encoding="utf-8").write("\n".join(out) + "\n")
print("REPLACED=2")
