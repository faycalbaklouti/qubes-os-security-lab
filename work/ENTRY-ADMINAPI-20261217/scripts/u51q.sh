
cd /srv/qubes-lab/runs/completion-20261212
for f in JUDGE-QUEUE/items/EXP-U51-ver-qubes-mgmt-salt-template-gui-admin-rwx.json JUDGE-QUEUE/items/EXP-U51-qubes-doc-gui-domain-admin-rights.json; do echo "######## $f"; python3 - "$f" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
for k in ('id','lane','kind','target','title','notes','planned','proof','priority'):
    if k in d: print(k, ':', str(d[k])[:1500])
for p in d.get('planned',[]):
    try:
        t=open(p).read(); print('---- planned', p, len(t)); print(t[:3500])
    except Exception as e: print('planned read error', p, e)
PY
done
echo "######## O3 phrasing check"; grep -n -iE '_set\.add|before.{0,40}pre-assign|pre-assign.{0,80}(stays|remains|kept|left)|refused.{0,60}assign' EXP-U2/finding-03/report.md EXP-U18/covered-clean.md EXP-U41/covered-clean.md RESUBMIT-V3-app-linux-usb-proxy-2/PR-65/plan-context.md RESUBMIT-CODE-core-admin-w2c/PR-1021/TRACKER-NOTE.md 2>/dev/null | head -20
for d in done claimed held; do ls JUDGE-QUEUE/$d 2>/dev/null | grep -E 'EXP-U51-ver-qubes-mgmt-salt-template-gui|EXP-U51-qubes-doc-gui' | sed "s|^|$d/|"; done
