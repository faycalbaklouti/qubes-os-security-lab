
cd /srv/qubes-lab/runs/completion-20261212
echo "######## EXP-U2 covered-clean head"; head -c 9000 EXP-U2/covered-clean.md
echo; echo "######## c_admin_api"; python3 -c "
import json;d=json.load(open('/srv/qubes-lab/tracker/verification/full-tcb-proof-2026-12-10/extracted_entrypoints.json'))
c=d['c_admin_api']; print(type(c)); s=json.dumps(c, indent=0); print(len(s)); print(s[:5000]); print(json.dumps(d.get('scope_note'))[:800])"
echo "######## tracker upstream-delta-2026-12-14 admin lines"; grep -n -iE 'api/admin|api/misc|api/internal|ext/admin|decorator|wants_arg|dest_adminvm|0843cf91' /srv/qubes-lab/tracker/docs/audits/upstream-delta-2026-12-14.md | head -20
echo "######## any lane mentioning 0843cf91 or wants_arg or dest_adminvm"; grep -rlE '0843cf91|wants_arg|dest_adminvm|api_dest_adminvm' --include='*.md' --include='*.txt' --include='*.json' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -20
