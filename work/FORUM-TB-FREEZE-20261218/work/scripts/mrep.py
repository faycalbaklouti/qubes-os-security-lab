import json, glob, sys
for f in sys.argv[1:]:
    for p in sorted(glob.glob('logs/%s.jsonl' % f)):
        for l in open(p):
            r=json.loads(l); d=r.get('detect',{}); k=d.get('clock',{}); m=d.get('main_thread',{})
            print(p[5:-6], r['run'], r.get('verdict'), (d.get('window') or {}).get('geometry'), m.get('state_samples'), 'tb', k.get('tb_start_uptime_s'))
            for x in (k.get('xprobe') or [])[:6]: print('     ', x[:200])
