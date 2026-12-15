import json,urllib.request,os,sys
TOK=open('/home/user/ghub').read().strip()
H={'Authorization':f'token {TOK}','Accept':'application/vnd.github+json'}
def api(u):
    out=[];url='https://api.github.com'+u
    while url:
        r=urllib.request.urlopen(urllib.request.Request(url,headers=H),timeout=60)
        d=json.loads(r.read())
        if isinstance(d,list): out+=d
        else: return d
        l=r.headers.get('Link','');url=None
        for p in l.split(','):
            if 'rel="next"' in p: url=p[p.find('<')+1:p.find('>')]
    return out
prs="""arkenoi/qubes-win-idd-driver 11
QubesOS/qubes-core-qrexec 259
QubesOS/qubes-core-qrexec 257
QubesOS/qubes-core-qrexec 261
QubesOS/qubes-core-qrexec 256
QubesOS/qubes-core-qrexec 262
QubesOS/qubes-gui-daemon 191
QubesOS/qubes-app-linux-split-gpg2 43
QubesOS/qubes-linux-utils 156
QubesOS/qubes-core-vchan-xen 49
QubesOS/qubes-core-admin-linux 250
Whonix/kloak 60
QubesOS/qubes-core-admin 1017
QubesOS/qubes-core-admin 1010
QubesOS/qubes-core-admin 1014
QubesOS/qubes-core-admin-client 544
QubesOS/qubes-core-admin-client 542
QubesOS/qubes-desktop-linux-common 84
QubesOS/qubes-core-qubesdb 88
QubesOS/qubes-core-qubesdb 89
Gizooyx/qubes-os-helper 2
Rudd-O/ansible-qubes 23
arkenoi/qubes-dispvm-fetch 2
QubesOS/qubes-builderv2 272
BawdyAnarchist/quBSD 14
QubesOS/rust-vmm 1
QubesOS/qubes-gui-agent-linux 280
QubesOS/qubes-core-agent-linux 707
QubesOS/qubes-app-linux-pdf-converter 67
QubesOS/qubes-app-linux-split-ssh 3
mirage/qubes-mirage-firewall 241
mirage/qubes-mirage-firewall 242"""
items=[('pr',*l.split()) for l in prs.splitlines()]+[('issue',r,str(n)) for r,n in json.load(open('issues.json'))]
if len(sys.argv)>1: items=[i for i in items if f'{i[1]}#{i[2]}' in sys.argv[1:]]
os.makedirs('items',exist_ok=True)
for kind,repo,n in items:
    i=api(f'/repos/{repo}/issues/{n}')
    d={'kind':kind,'repo':repo,'n':int(n),'state':i['state'],'title':i['title'],'author':i['user']['login'],'body':i['body'] or '','updated':i['updated_at']}
    d['comments']=[(c['user']['login'],c['created_at'],c['body']) for c in api(f'/repos/{repo}/issues/{n}/comments')]
    if 'pull_request' in i:
        p=api(f'/repos/{repo}/pulls/{n}')
        d.update(draft=p['draft'],merged=p['merged'],head=p['head']['sha'],files=p['changed_files'],add=p['additions'],dele=p['deletions'])
        d['reviews']=[(r['user']['login'],r['state'],r['body']) for r in api(f'/repos/{repo}/pulls/{n}/reviews')]
        d['rcomments']=[(c['user']['login'],c['path'],c['body']) for c in api(f'/repos/{repo}/pulls/{n}/comments')]
    fn=f"items/{repo.replace('/','__')}__{n}"
    json.dump(d,open(fn+'.json','w'))
    open(fn+'.md','w').write(d['body'])
    others=[c[0] for c in d['comments'] if c[0]!='faycalbaklouti']+[r[0] for r in d.get('reviews',[]) if r[0]!='faycalbaklouti']+[c[0] for c in d.get('rcomments',[]) if c[0]!='faycalbaklouti']
    print(f"{repo}#{n} {kind} {d['state']} author={d['author']} draft={d.get('draft')} body={len(d['body'])} details={d['body'].count('<details')} others={sorted(set(others))} mine_comments={sum(1 for c in d['comments'] if c[0]=='faycalbaklouti')}")
