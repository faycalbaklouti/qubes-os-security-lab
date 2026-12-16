import json, hashlib, shutil, datetime
R='/srv/qubes-lab/runs/completion-20261212'
p=R+'/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321.json'
it=json.load(open(p))
body=open(it['body_file'],'rb').read(); title=open(it['title_file']).read().strip()
bsha=hashlib.sha256(body).hexdigest()
print('body sha', bsha); print('title', title, title==it['title'])
ts=datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
shutil.copy(p, R+'/RESUBMIT-V3-ISSUES-qi-2/ISSUE-qubes-issues-11321/queue-item.pre-holdfix2-'+ts+'.json')
m=it['models']
m['verification']='Kimi K3 (first verification of the finding, 1 Dec); Claude Opus 5.5 (the end-to-end run on bare-metal Qubes OS 4.3.2 recorded on this proof page)'
m['text']='Claude Opus 5.5 (body written by prose_writer.py, which reported model=claude-opus-5-5; facts list and restorations by this lane on Claude Opus 5.5); cut-only council rounds and reader test by GPT 6.3 Astra; earlier body text, replaced by this one: Gemini 4 Neon (first version) and Claude Opus 5.5 (edits of 12 Dec)'
m.pop('holdfix_plan_and_restorations',None)
m['hold_fixes']='Claude Opus 5.5 (this lane: plans, restorations, this models record); plan critique by GPT 6.3 Astra'
it['models']=m
it['notes']+=(' HOLD FIX 2 '+ts+' (answers the pre-judge hold of 2026-12-16T06:31:29Z): models.verification corrected from RESUBMIT-ATTRIB/attribution.json '
 '(#704 verification: Claude Opus 5.5 for the bare-metal run that produced proofs/QubesOS__qubes-core-agent-linux__704, Kimi K3 for the first verifier verdict); '
 'models.text now names the earlier body models from the same record instead of pointing at an internal file; the hold-fix key is now hold_fixes. '
 'Title and body unchanged (body sha256 '+bsha+'). '
 'ORCHESTRATOR ACTION NEEDED before the re-judge: the proof page at tracker e6bda3776427 still shows the old models table. This lane cannot push to the tracker (read-only for lanes; gate_push.py and the tracker lock are not on aws2), '
 'and the automatic list in models_step.py skips this item because its verdict is a hold and its notes already name the tool. Run it for this id explicitly on the orchestrator host: '
 'python3 /srv/qubes-lab/tracker/ops/tools/models_step.py RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321 ; it rewrites the models section of proofs/QubesOS__qubes-core-agent-linux__704/README.md and repoints body.md and proof to the new commit (only the proof URL in body.md changes).')
s=json.dumps(it,indent=1)+'\n'
open(p,'w').write(s); open(R+'/RESUBMIT-V3-ISSUES-qi-2/ISSUE-qubes-issues-11321/queue-item.json','w').write(s)
json.load(open(p)); print(json.dumps(it['models'],indent=1)); print(it['proof'])
