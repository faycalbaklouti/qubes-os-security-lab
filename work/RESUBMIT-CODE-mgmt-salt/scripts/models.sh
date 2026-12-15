cd /srv/qubes-lab/runs/completion-20261212
for l in EXP-U17 EXP-U17-ver EXP-U17-sec2 EXP-U17-rev EXP-U17-REV2 EXP-U17-fablecr JQ-EXP-U17-REV2; do
  echo "################ $l"
  ls $l 2>/dev/null | head -30 | tr '\n' ' '; echo
  for f in $l/lane.conf $l/MODEL $l/model.txt; do [ -f $f ] && { echo "$f: $(cat $f)"; }; done
  grep -h -i -m6 -E '(session |lane )?model|claude|gemini|gpt-|fable|opus' $l/SUMMARY.md $l/STATUS $l/NOTES.md 2>/dev/null | cut -c1-300 | head -8
done
echo "################ ACTIONS / records for the model of each lane"
grep -n -i -E 'EXP-U17' /srv/qubes-lab/tracker/ops/completion-2026-12-12/ACTIONS.md 2>/dev/null | cut -c1-400 | tail -12
ls /srv/qubes-lab/runs/completion-20261212/ | grep -i -E 'MODEL-MIX|models|ledger' | head
