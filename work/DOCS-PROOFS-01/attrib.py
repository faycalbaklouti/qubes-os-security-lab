import json,sys
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'))
want = sys.argv[1:]
for x in d['attribution']:
    if x['item'] not in want: continue
    print('=====', x['item'], '|', x.get('title','')[:70], '| era', x.get('era'))
    for step, lst in x.get('steps', {}).items():
        if isinstance(lst, list):
            for e in lst:
                if isinstance(e, dict):
                    print('   %-12s %-28s share=%s lane=%s | %s' % (step, e.get('model'), e.get('share'), str(e.get('session_or_lane'))[:60], str(e.get('basis'))[:110]))
                else:
                    print('   %-12s %s' % (step, str(e)[:200]))
        else:
            print('   %-12s %s' % (step, json.dumps(lst)[:260]))
    for k in ('line','models_line','unknown','fully_attributed','dropped_under_3pct'):
        if k in x: print('   ', k, ':', json.dumps(x[k], ensure_ascii=False)[:600])
