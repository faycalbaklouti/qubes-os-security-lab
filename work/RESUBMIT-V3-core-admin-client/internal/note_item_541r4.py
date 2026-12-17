
import json, os, sys
p = sys.argv[1]
add = sys.argv[2]
raw = open(p, 'rb').read()
print('non-ascii bytes in original:', sum(1 for b in raw if b > 127))
d = json.loads(raw)
before = {k: v for k, v in d.items() if k != 'notes'}
d['notes'] = d['notes'].rstrip() + ' ' + add
json.dump(d, open(p + '.tmp', 'w'), indent=1, ensure_ascii=False)
os.replace(p + '.tmp', p)
e = json.load(open(p))
print('other fields unchanged:', {k: v for k, v in e.items() if k != 'notes'} == before)
print('notes tail:', e['notes'][-420:])
