import json, re
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/'
for f in ['QubesOS__qubes-core-admin__1046.json','QubesOS__qubes-core-admin__1048.json','QubesOS__qubes-core-admin__1049.json','QubesOS__qubes-core-admin__1050.json','QubesOS__qubes-core-admin__1051.json','QubesOS__qubes-issues__11425.json','QubesOS__qubes-linux-kernel__1438.json']:
    d=json.load(open(S+f))
    print(f, d.get('state'), d.get('createdAt'), sorted(set(re.findall(r'proofs/([A-Za-z0-9_.-]+)', d['body']))))
