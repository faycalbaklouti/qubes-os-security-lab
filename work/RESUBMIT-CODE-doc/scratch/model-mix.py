#!/usr/bin/python3
import collections
import json
import sys

counts = collections.Counter()
first, last = {}, {}
for line in open(sys.argv[1], errors='replace'):
    try:
        d = json.loads(line)
    except ValueError:
        continue
    msg = d.get('message') if isinstance(d.get('message'), dict) else d
    if msg.get('role') != 'assistant':
        continue
    model = msg.get('model') or d.get('model') or '?'
    provider = msg.get('provider') or d.get('provider') or ''
    key = (provider + '/' + model).strip('/')
    counts[key] += 1
    stamp = d.get('timestamp') or msg.get('timestamp') or ''
    first.setdefault(key, stamp)
    last[key] = stamp
for key, n in counts.most_common():
    print('%6d  %s  (first %s, last %s)' % (n, key, first[key], last[key]))
print('total assistant messages: %d' % sum(counts.values()))
