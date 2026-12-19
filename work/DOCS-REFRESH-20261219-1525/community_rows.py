import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
want=['Nio692001/qubes-bsd-guests/issues/1','alex-schose/qubes-mcp/issues/2','alex-schose/qubes-mcp/issues/3','alex-schose/qubes-mcp/issues/4','slchris/qubes-salt-config/issues/98','slchris/qubes-air/issues/123','fwupd/fwupd/pull/11617']
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a): return a.get('login') if isinstance(a,dict) else a
print('taken_at', idx['taken_at'])
for it in idx['items']:
    if not any(it['url'].endswith(w) for w in want): continue
    d=json.load(open(os.path.join(R,it['file'])))
    others=[(c.get('createdAt'), who(c.get('author'))) for c in N(d.get('comments')) if who(c.get('author'))!='faycalbaklouti']
    revs=[(r.get('submittedAt'), who(r.get('author')), r.get('state')) for r in N(d.get('reviews')) if who(r.get('author'))!='faycalbaklouti']
    print(it['url'].replace('https://github.com/',''), '| state', d.get('state'), '| updated', it.get('updatedAt'), '| comments by others', others, '| reviews by others', revs)
