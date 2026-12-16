import json,hashlib,sys
spec=json.load(sys.stdin); RL='/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-2'; Q='/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items'
for iid,s in spec.items():
    p=f'{Q}/{iid}.json'; it=json.load(open(p)); d=f'{RL}/{s["dir"]}'
    body=f'{d}/body.md'; it['body_file']=body; it['planned']=[body]
    if s['title']:
        t=open(f'{d}/title.txt').read().strip(); it['title']=t; it['title_file']=f'{d}/title.txt'; it['planned'].append(f'{d}/title.txt')
    else:
        it.pop('title_file',None)
    it['council_rounds']=s['rounds']; it['proof']=s['proof']; it['models']=s['models']; it['plan']=f'{d}/PLAN.md'
    it['planned_body_sha256']=hashlib.sha256(open(body,'rb').read()).hexdigest()
    it['style_check']=f'{d}/style-check.txt'; it['notes']=s['note']; it['not_before']=''
    if s.get('held'): it['lane_hold']='needs GRANT-ROUND-4 from the orchestrator (see notes)'
    else: it.pop('lane_hold',None)
    json.dump(it,open(p,'w'),indent=1); open(p,'a').write('\n')
    print('updated',iid,it['title'][:60],len(it['planned']))
