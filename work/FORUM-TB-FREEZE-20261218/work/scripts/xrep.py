import json, glob, sys
for f in sys.argv[1:]:
    for p in sorted(glob.glob('logs/%s.jsonl' % f)):
        for l in open(p):
            r=json.loads(l); d=r.get('detect',{}); k=d.get('clock',{})
            print(p[5:-6], r['run'], (d.get('window') or {}).get('geometry'), 'tb', k.get('tb_start_uptime_s'), 'layout', r.get('layout_mm'))
            for x in (k.get('xprobe') or []): print('     ', x[:160])
