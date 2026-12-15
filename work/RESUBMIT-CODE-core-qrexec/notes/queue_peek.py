#!/usr/bin/env python3
import json
import pathlib
import sys

q = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE")
mode = sys.argv[1] if len(sys.argv) > 1 else "list"

if mode == "readme":
    print((q / "README.md").read_text())
elif mode == "list":
    for sub in ("items", "claimed", "done", "held"):
        names = sorted(p.name for p in (q / sub).iterdir())
        ours = [n for n in names if "RESUBMIT-CODE" in n or "qrexec-263" in n or "10914" in n]
        print(f"{sub}: {len(names)} entries; RESUBMIT-CODE or #263:", ours)
    for p in sorted((q / "items").glob("RESUBMIT-CODE-*.json")):
        d = json.loads(p.read_text())
        print(p.name, "|", d.get("kind"), "|", d.get("target"), "| not_before", repr(d.get("not_before")),
              "| keys", ",".join(d.keys()))
elif mode == "show":
    for name in sys.argv[2:]:
        p = q / name
        print("=====", name, p.stat().st_size if p.exists() else "MISSING")
        if p.exists():
            if p.suffix == ".json":
                d = json.loads(p.read_text())
                for k, v in d.items():
                    print(f"[{k}] {json.dumps(v, ensure_ascii=False) if not isinstance(v, str) else v}")
            else:
                print(p.read_text())
