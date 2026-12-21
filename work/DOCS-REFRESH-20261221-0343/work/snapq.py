
import json,glob,os,sys
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
want=['QubesOS__qubes-core-agent-linux__712','fwupd__fwupd__11617','QubesOS__qubes-mgmt-salt__50','QubesOS__qubes-gui-agent-linux__280','QubesOS__qubes-core-agent-linux__705','QubesOS__qubes-core-admin-client__543','QubesOS__qubes-core-admin-client__541','QubesOS__rust-vmm__1','QubesOS__qubes-core-admin__1047','QubesOS__qubes-core-qrexec__263','QubesOS__qubes-issues__11425']
cut='2026-12-20T21:40'
for w in want:
    f=os.path.join(S,w+'.json')
    if not os.path.exists(f):
        print('MISSING',w); continue
    d=json.load(open(f))
    print('=====',w,'state=',d.get('state'),'isDraft=',d.get('isDraft'),'merged=',d.get('merged') or d.get('mergedAt'),'updatedAt=',d.get('updatedAt'))
    print('  labels:',[l.get('name') if isinstance(l,dict) else l for l in (d.get('labels') or [])])
    keys=list(d.keys())
    for k in ('comments','reviews','timeline','events','commits'):
        v=d.get(k)
        if not v: continue
        if isinstance(v,dict): v=v.get('nodes') or v.get('items') or []
        for c in v:
            t=c.get('createdAt') or c.get('submittedAt') or c.get('committedDate') or c.get('authoredDate') or ''
            if t>=cut:
                a=c.get('author')
                a=a.get('login') if isinstance(a,dict) else a
                body=(c.get('body') or c.get('messageHeadline') or c.get('state') or '')
                print('  ',k,t,a,c.get('state',''),'|',body[:400].replace(chr(10),' / '))
                for ic in (c.get('comments') or {}).get('nodes',[]) if isinstance(c.get('comments'),dict) else (c.get('comments') or []):
                    print('      inline',ic.get('createdAt'),(ic.get('author') or {}).get('login') if isinstance(ic.get('author'),dict) else ic.get('author'),'|',(ic.get('body') or '')[:300].replace(chr(10),' / '))
