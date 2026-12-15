import json,sys
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'))
for x in d['attribution']:
    if x['item'] in sys.argv[1:]:
        print('=====', x['item'])
        for step, lst in x.get('steps', {}).items():
            for e in (lst if isinstance(lst, list) else [lst]):
                if isinstance(e, dict): print('  ', step, '|', e.get('model'), '|', str(e.get('session_or_lane'))[:70], '|', str(e.get('basis'))[:200])
        for u in x.get('unknown', []): print('   UNKNOWN', u.get('step'), '|', str(u.get('reason'))[:400])
        print('   line:', x.get('line'))
