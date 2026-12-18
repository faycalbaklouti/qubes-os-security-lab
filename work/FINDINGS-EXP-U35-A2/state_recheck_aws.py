import json
import os
import re

R = "/srv/qubes-lab/runs/completion-20261212"
WORDS = re.compile(r"virgl|virtgpu|rutabaga|amdgpu|vhost", re.I)

index = json.load(open(f"{R}/GITHUB-SNAPSHOT/INDEX.json"))
items = index.get("items", index if isinstance(index, list) else [])
print("snapshot taken_at:", index.get("taken_at") if isinstance(index, dict) else "?", "items:", len(items))
for item in items:
    if WORDS.search(json.dumps(item)):
        print("snapshot match:", item.get("url"), "|", item.get("title"))

for sub in ("items", "claimed", "held", "done"):
    folder = f"{R}/JUDGE-QUEUE/{sub}"
    if os.path.isdir(folder):
        for name in sorted(os.listdir(folder)):
            if "EXP-U35" in name or "U35" in name:
                print(f"JUDGE-QUEUE/{sub}/{name}")

lane = f"{R}/FINDINGS-EXP-U35-A2"
print("lane dir exists:", os.path.isdir(lane), sorted(os.listdir(lane)) if os.path.isdir(lane) else "")
