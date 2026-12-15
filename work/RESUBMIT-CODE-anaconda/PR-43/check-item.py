
import json, os, sys
item = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-anaconda/PR-43/queue-item.json'))
missing = [p for p in item['planned'] if not os.path.exists(p)]
print('planned:', len(item['planned']), 'missing:', missing)
proof = item['proof'].split(' ')[0]
print('proof dir exists:', os.path.isdir(proof), proof)
q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
hits = []
for sub in ('items', 'claimed', 'held', 'prejudge'):
    d = os.path.join(q, sub)
    for name in os.listdir(d):
        p = os.path.join(d, name)
        if os.path.isdir(p):
            if 'anaconda-4' in name: hits.append(p)
            continue
        try:
            t = open(p, errors='replace').read()
        except Exception:
            continue
        if 'qubes-anaconda#43' in t or 'qubes-anaconda/pull/43' in t:
            hits.append(p)
print('existing queue entries that mention the PR:', hits)
sys.exit(1 if missing else 0)
