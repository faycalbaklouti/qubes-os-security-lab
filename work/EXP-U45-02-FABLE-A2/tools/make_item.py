import hashlib
import json
import sys

W = '/srv/lanes/EXP-U45-02-FABLE-A2/work'
prose = sys.argv[1]
item = json.load(open(f'{W}/queue-item.template.json'))
body = open(f'{W}/texts/pr-body.md', 'rb').read()
trailer = open(f'{W}/texts/pr-body.trailer.md').read()
models = next(line for line in trailer.splitlines() if line.startswith('Models used:'))
item['council']['prose'] = prose
item['models'] = models
item['notes'] = ' '.join(open(f'{W}/queue-notes.txt').read().split('\n')).strip()
item['body_sha256'] = hashlib.sha256(body).hexdigest()
assert models in body.decode()
assert item['title'] + '\n' == open(f'{W}/texts/pr-title.txt').read()
open(f'{W}/EXP-U45-02-FABLE-A2.json', 'w').write(json.dumps(item, indent=1) + '\n')
print(json.dumps({k: (v if len(str(v)) < 160 else str(v)[:160] + '...') for k, v in item.items()}, indent=1))
