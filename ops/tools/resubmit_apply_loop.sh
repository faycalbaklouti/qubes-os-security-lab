#!/bin/bash
L=/home/user/sec/ledger
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
LIST='import json, os, glob
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
for p in sorted(glob.glob(Q + "/verdicts/*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(Q + x) for x in ("/held/" + i + ".md", "/done/" + i + ".md", "/claimed/" + i)):
        continue
    try:
        v = json.load(open(p)); item = json.load(open(Q + "/items/" + i + ".json"))
    except (ValueError, OSError):
        continue
    if v.get("decision") == "post":
        print(i, item.get("kind", ""))'
while true; do
  timeout 3000 python3 "$L/proof_step.py"
  python3 "$L/prejudge_launcher.py"
  timeout 120 ssh -n "${SSHO[@]}" aws "python3 -c '$LIST'" 2>/dev/null | while read -r id kind; do
    case "$kind" in
      pr-revision|pr-keep|pr-body-edit) tool=resubmit_apply.py ;;
      comment|reply|issue-edit|new-issue|new-pr) tool=post_apply.py ;;
      *) echo "APPLY-SKIP $id kind=$kind"; continue ;;
    esac
    out=$(timeout 1800 python3 "$L/$tool" "$id" 2>&1); rc=$?
    { echo "$(date -u +%FT%TZ) $id $tool rc=$rc"; echo "$out" | tail -n 20; } >> "$L/resubmit_apply.log"
    echo "APPLY-$rc $id ($tool) $(echo "$out" | grep -m1 -E '^- (PR|URL|issue|comment):|Reason:|refused' | cut -c1-200)"
  done
  sleep 300
done
