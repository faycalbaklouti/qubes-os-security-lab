#!/bin/sh
set -eu
[ $# -eq 2 ] || { echo "usage: run_round.sh <pr-number> <round>  (prose council round on PR-<n>/body-next.md)" >&2; exit 2; }
n=$1
round=$2
L=/srv/lanes/RESUBMIT-PROSE-core-admin-w2d
W=$L/work/PR-$n
S=$L/scratch/in/PR-$n
case $n in
  1025) readme=tracker-created-by-removed-qube-README.md ;;
  1026) readme=tracker-paranoid-restore-policy-README.md ;;
  1030) readme=tracker-dom0-home-chown-README.md ;;
  *) echo "unknown PR $n" >&2; exit 1 ;;
esac
cd "$W"
cp body-next.md body.md
cp body.md "body-round-$round.md"
set -- --context "$S/FACTS.md"
for p in "$S"/0*.patch; do set -- "$@" --context "$p"; done
set -- "$@" --context "$W/PLAN.md" --context "$L/scratch/in2/$readme" --context "$W/attribution-entry.json"
for r in RESPONSES-round-*.md RESPONSES-plan-round-*.md; do
  if [ -f "$r" ]; then set -- "$@" --context "$W/$r"; fi
done
python3 /srv/lanes/council.py --item "RESUBMIT-PROSE-core-admin-w2d-$n" --round "$round" --kind prose \
  --repo QubesOS/qubes-core-admin --author anthropic/claude-opus-5-5 "$@" "$W/body-round-$round.md" \
  > "council-round-$round.log" 2>&1 && rc=0 || rc=$?
echo "council exit $rc" >> "council-round-$round.log"
tail -8 "council-round-$round.log"
