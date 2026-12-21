
import json
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
d=json.load(open(S+'/fwupd__fwupd__11617.json'))
for c in d['comments'] if isinstance(d['comments'],list) else d['comments'].get('nodes',[]):
    if c.get('createdAt','')>='2026-12-20T21:00':
        print('-----', c.get('createdAt'), (c.get('author') or {}).get('login') if isinstance(c.get('author'),dict) else c.get('author'), c.get('url'))
        print(c.get('body'))
print('=== keys of mgmt-salt 50:')
d=json.load(open(S+'/QubesOS__qubes-mgmt-salt__50.json'))
print(list(d.keys()))
for k,v in d.items():
    if isinstance(v,(dict,list)):
        s=json.dumps(v)
        if '2026-12-20T23' in s:
            i=s.find('2026-12-20T23')
            print('  key',k,'...',s[max(0,i-600):i+300])
