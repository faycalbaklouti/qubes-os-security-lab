#!/bin/bash
L=/home/user/sec/ledger
# The posting check runs on aws2, where the linguistic detectors can run (prose guide 5.1, 15 Dec).
export RESUBMIT_STYLE_CHECK=$L/style_check_remote.sh
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
LIST='import json, os, glob
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
rows = []
for p in sorted(glob.glob(Q + "/verdicts/*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(Q + x) for x in ("/held/" + i + ".md", "/done/" + i + ".md", "/claimed/" + i)):
        continue
    try:
        v = json.load(open(p)); item = json.load(open(Q + "/items/" + i + ".json"))
    except (ValueError, OSError):
        continue
    if v.get("decision") == "post":
        rows.append((0 if item.get("priority") == "maintainer" or item.get("kind") == "reply" else 1, i, item.get("kind", "")))
# Answers to a maintainer review are applied first (user, 16 Dec: maintainer reviews first).
for _, i, kind in sorted(rows):
    print(i, kind)'
while true; do
  timeout 3000 python3 "$L/proof_step.py"
  # An item its lane updated after a hold is judged again, with its proof page's model list refreshed first.
  python3 "$L/prejudge_launcher.py" --requeue
  # The proof page lists the models of each step before the pre-judge reads it (user, 15 Dec: "One sentence + proof page").
  timeout 1800 python3 "$L/models_step.py"
  # Links to items posted in the last pass go in before any judge reads the item (16 Dec, #1029).
  python3 "$L/links_step.py"
  python3 "$L/prejudge_launcher.py"
  timeout 900 python3 "$L/holds_step.py"
  timeout 120 ssh -n "${SSHO[@]}" aws "python3 -c '$LIST'" 2>/dev/null | while read -r id kind; do
    case "$kind" in
      pr-revision|pr-keep|pr-body-edit) tool=resubmit_apply.py ;;
      comment|reply|comment-edit|issue-edit|new-issue|new-pr|close-with-comment|pr-withdraw) tool=post_apply.py ;;
      *) echo "APPLY-SKIP $id kind=$kind"; continue ;;
    esac
    # stdin stays empty: the tools' ssh calls would otherwise read the rest of this list, so a pass posted only one item.
    out=$(timeout 1800 python3 "$L/$tool" "$id" 2>&1 < /dev/null); rc=$?
    { echo "$(date -u +%FT%TZ) $id $tool rc=$rc"; echo "$out" | tail -n 20; } >> "$L/resubmit_apply.log"
    echo "APPLY-$rc $id ($tool) $(echo "$out" | grep -m1 -E '^- (PR|URL|issue|comment):|Reason:|refused' | cut -c1-200)"
  done
  # The apply phase can take a quarter of an hour; items that became ready meanwhile get their judges now, not a pass later.
  timeout 1800 python3 "$L/models_step.py"
  python3 "$L/links_step.py"
  python3 "$L/prejudge_launcher.py"
  # Two minutes, not five: a maintainer's reply waits at most one short pass between its stages (16 Dec).
  sleep 120
done
