import collections, json, sys
for path in sys.argv[1:]:
    counts = collections.Counter()
    for line in open(path, errors='replace'):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        msg = entry.get('message') if isinstance(entry.get('message'), dict) else entry
        if not isinstance(msg, dict) or msg.get('role') != 'assistant':
            continue
        model = msg.get('model') or entry.get('model') or '?'
        provider = msg.get('provider') or entry.get('provider') or ''
        counts[(provider + '/' + model) if provider else model] += 1
    print(path.split('/')[-1][:40], dict(counts))
