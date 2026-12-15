#!/usr/bin/env python3
import shutil, importlib.util
from pathlib import Path

W = Path("/srv/lanes/EXP-U51")
OUT = W / "out"
spec = importlib.util.spec_from_file_location("ap", W / "lab/scripts/assemble-proofs.py")
src = (W / "lab/scripts/assemble-proofs.py").read_text().replace("\nmain()\n", "\n")
ns = {}
exec(compile(src, "assemble-proofs.py", "exec"), ns)
FOLDERS = ns["FOLDERS"]

missing = []
for name, (finding, logs, scripts) in FOLDERS.items():
    poc = OUT / finding / "poc"
    if poc.exists():
        shutil.rmtree(poc)
    poc.mkdir(parents=True)
    for f in logs:
        p = W / "lab/logs" / f
        if p.exists():
            shutil.copy2(p, poc / f)
        else:
            missing.append(f"{finding}: {f}")
    for s in scripts:
        for c in (W / f"lab/scripts/{s}.body.sh", W / f"lab/scripts/{s}.sh"):
            if c.exists():
                shutil.copy2(c, poc / c.name)
                break
        else:
            missing.append(f"{finding}: script {s}")
print("missing:", missing or "none")
for d in sorted(OUT.glob("finding-*")):
    print(d.name, sorted(x.name for x in d.iterdir()), len(list((d / "poc").iterdir())) if (d / "poc").exists() else 0)
