#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/EXP-U41/pr1013
cd $D
H='Accept: application/vnd.github+json'
curl -s -m 40 -H "$H" -A exp-u41-lane -o status.json 'https://api.github.com/repos/QubesOS/qubes-core-admin/commits/b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828/status'
curl -s -m 40 -H "$H" -A exp-u41-lane -o check-runs.json 'https://api.github.com/repos/QubesOS/qubes-core-admin/commits/b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828/check-runs'
python3 - <<'PY'
import json
s=json.load(open("status.json"))
print("combined state:", s.get("state"), "total:", s.get("total_count"), s.get("message",""))
for st in s.get("statuses",[]):
    print("  ", st["context"], st["state"], st.get("description"), st.get("target_url"), st.get("updated_at"))
c=json.load(open("check-runs.json"))
print("check runs:", c.get("total_count"), c.get("message",""))
for r in c.get("check_runs",[]):
    print("  ", r["name"], r["status"], r["conclusion"], r.get("html_url"))
PY
