import json,hashlib,os,time
R='/srv/qubes-lab/runs/completion-20261212'
L=R+'/XEN-QI-W-1'
p=R+'/JUDGE-QUEUE/items/XEN-QI-1-edit.json'
it=json.load(open(p))
b=L+'/planned/body.md'
h=hashlib.sha256(open(b,'rb').read()).hexdigest()
assert h=='85ebf20e8236e5619f93cfe327762b98ac7b4c6c3b039c2dfb7ccb1cfe5986da', h
it['planned']=[b]; it['planned_sha256']={b:h}; it['body_file']=b; it['body_sha256']=h
c=it['council']
C=R+'/COUNCIL/XEN-QI-1-edit'
c['rounds']=[r for r in c['rounds'] if r['round'] not in (3,4)]+[
 {"round":3,"kind":"plan","critic":"openai/gpt-6.3-astra","artifact":L+"/PLAN.md (hold-fix-2 section)","result":"blocking (1 point: reply claim wider than the mailbox check), fixed in the text","dir":C+"/round-3","dir_aws2":"/srv/lanes/council/XEN-QI-1-edit/round-3","summary":C+"/round-3/SUMMARY.md","responses":C+"/round-3/RESPONSES.md"},
 {"round":4,"kind":"issue","critic":"openai/gpt-6.3-astra","grant":C+"/GRANT-ROUND-4 (orchestrator decision 2026-12-21 11:59 UTC, XEN-QI-W-1/ORCHESTRATOR-DECISIONS.md)","context":L+"/work/live-body.md (live #11325 body, sha256 0a94212cd108c361e928b2a2d5cec25619be5801f011ea8474e6fd8ca65c1007)","result":"clean (0 open reader points)","dir":C+"/round-4","dir_aws2":"/srv/lanes/council/XEN-QI-1-edit/round-4","summary":C+"/round-4/SUMMARY.md","responses":C+"/round-4/RESPONSES.md","cuts_not_taken":"all cuts outside the two changed spots (orchestrator: change nothing else); the history-paragraph cut (adds S11 and S6 warnings); the title cut stub domain -> stubdomain"}]
c['final_from_last_round']="round-2 cut-body.md with only the report-history paragraph and the new Related line changed, as decided by the orchestrator; round 4 clean on that text; title = round-1 cut-title.txt, unchanged"
m=it.get('models',{})
m['text_holdfix2']="anthropic/claude-opus-5-5 (fresh session; report-history sentences and Related line)"
m['council_critic']="openai/gpt-6.3-astra (rounds 1 to 4; round 3 plan critique)"
it['models']=m
it['holdfix2']={"hold":"verdicts/XEN-QI-1-edit.json 2026-12-21T11:51:11Z","decision":L+"/ORCHESTRATOR-DECISIONS.md (2026-12-21 11:59 UTC)","fix":"Additional information: the report-history paragraph now gives the 2 Dec report, the 10 Dec follow-up with the boot-tested patch, the 21 Dec follow-up, 'As of 21 Dec, there was no reply to the report or either follow-up.' (the orchestrator's mailbox check of 11:59 UTC), and the 11 Dec xen-devel post; new line 'Related: #11435, a second ioreq path that the Xen 4.19.6 patch doesn't fix.' after the workaround line. Nothing else changed (diff checked by script against 3ce02405).","style_check":"0 failures, 3 warnings (W12, W11, S6), the same as the judged body, answered in XEN-QI-W-1/NOTES.md; output in XEN-QI-W-1/work/style-final3.txt"}
it['notes']=it['notes'].rstrip()+"\nHold fix 2 (21 Dec): report history and the Related: #11435 line updated per ORCHESTRATOR-DECISIONS.md 11:59 UTC. Post-time re-check: any reply on the security@xenproject.org thread after 11:59 UTC 21 Dec would make the reply sentence stale."
it['not_before']=''
json.dump(it,open(p+'.tmp','w'),indent=1,ensure_ascii=False); os.replace(p+'.tmp',p)
v=R+'/JUDGE-QUEUE/verdicts/XEN-QI-1-edit.json'
print('ok',h,os.path.getmtime(p)>os.path.getmtime(v))
