import collections, glob, json, sys
for lane in sys.argv[1:]:
    files = sorted(glob.glob('/srv/lanes/%s/out.jsonl' % lane) + glob.glob('/srv/lanes/%s/attempt-*/out.jsonl' % lane))
    total = collections.Counter()
    for f in files:
        c = collections.Counter()
        for line in open(f, errors='replace'):
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            if ev.get('type') != 'message_end':
                continue
            msg = ev.get('message') or {}
            if msg.get('role') != 'assistant':
                continue
            model = msg.get('model') or ev.get('model') or '?'
            prov = msg.get('provider') or ''
            c[(prov + '/' if prov else '') + model] += 1
        total.update(c)
        print(lane, f.split('/srv/lanes/')[1], dict(c))
    print(lane, 'TOTAL', dict(total))
