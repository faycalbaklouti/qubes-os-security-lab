#!/bin/bash
L=/home/user/sec/ledger
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
LIST='import json, os, glob, datetime
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
now = datetime.datetime.now(datetime.timezone.utc)
for p in sorted(glob.glob(Q + "/verdicts/*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(Q + x) for x in ("/held/" + i + ".md", "/done/" + i + ".md", "/claimed/" + i)):
        continue
    try:
        v = json.load(open(p)); item = json.load(open(Q + "/items/" + i + ".json"))
    except (ValueError, OSError):
        continue
    nb = item.get("not_before") or v.get("not_before") or ""
    if v.get("decision") == "post" and (not nb or datetime.datetime.fromisoformat(nb.replace("Z", "+00:00")) <= now):
        print(i)'
while true; do
  python3 "$L/prejudge_launcher.py"
  for id in $(timeout 120 ssh -n "${SSHO[@]}" aws "python3 -c '$LIST'" 2>/dev/null); do
    out=$(timeout 1800 python3 "$L/resubmit_apply.py" "$id" 2>&1); rc=$?
    echo "$(date -u +%FT%TZ) $id rc=$rc" >> "$L/resubmit_apply.log"
    echo "$out" | tail -n 20 >> "$L/resubmit_apply.log"
    echo "APPLY-$rc $id $(echo "$out" | grep -m1 -E '^- PR:|Reason:|refused' | cut -c1-200)"
  done
  sleep 300
done
