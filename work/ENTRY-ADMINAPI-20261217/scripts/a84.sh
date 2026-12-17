
cd /srv/qubes-lab/runs/completion-20261212
echo "#### advisory 84"; head -c 5000 /srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
echo; echo "#### PRIO-PARANOID/EXP-U23-note.md (device lines)"; grep -n -iE 'device|pci|11323|local-rwx|limited' PRIO-PARANOID/EXP-U23-note.md | head -20
echo "#### EXP-U51-01 plan-evidence (device lines)"; grep -n -iE 'device|pci|11323|local-rwx' COUNCIL/EXP-U51-01-FABLE/round-3/inputs/plan-evidence.md | head -20
echo "#### #11416 issue body"; ls GITHUB-SNAPSHOT | grep -E '11416|11323' ; python3 - <<'PY'
import json,glob
for f in glob.glob('GITHUB-SNAPSHOT/*11416*.json'):
    d=json.load(open(f)); print(f, d.get('title'), d.get('state'))
    print((d.get('body') or '')[:3500])
    for c in d.get('comments',[]): 
        a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
        print('--- comment', a, (c.get('body') or '')[:800])
PY
