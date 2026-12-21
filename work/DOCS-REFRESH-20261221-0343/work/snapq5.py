
import json
for n in ['QubesOS__qubes-core-admin-client__543','QubesOS__qubes-mgmt-salt__50']:
    d=json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/'+n+'.json'))
    cs = d['comments'] if isinstance(d['comments'],list) else d['comments'].get('nodes',[])
    for c in cs:
        if (c.get('author') or {}).get('login')=='qubesos-bot':
            b=c.get('body','')
            print('=====',n,c.get('createdAt'),c.get('updatedAt'),len(b))
            print(b[:1800])
