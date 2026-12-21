import json,hashlib,os
R='/srv/qubes-lab/runs/completion-20261212'
p=R+'/JUDGE-QUEUE/items/XEN-QI-1-edit.json'
it=json.load(open(p))
b=R+'/XEN-QI-W-1/planned/body.md'
h=hashlib.sha256(open(b,'rb').read()).hexdigest()
assert h=='3ce02405dde87136502740cb1d4db8d0769dca08f8408ed2787aa6fc72533cee'
it['planned']=[b]; it['planned_sha256']={b:h}; it['body_file']=b; it['body_sha256']=h
c=it['council']
c['rounds']=[r for r in c['rounds'] if r['round']!=2]+[{"round":2,"kind":"issue","critic":"openai/gpt-6.3-astra","context":R+"/XEN-QI-W-1/work/live-body.md (live #11325 body, sha256 0a94212cd108c361e928b2a2d5cec25619be5801f011ea8474e6fd8ca65c1007)","result":"clean (0 open reader points)","dir":R+"/COUNCIL/XEN-QI-1-edit/round-2","dir_aws2":"/srv/lanes/council/XEN-QI-1-edit/round-2","summary":R+"/COUNCIL/XEN-QI-1-edit/round-2/SUMMARY.md","responses":R+"/COUNCIL/XEN-QI-1-edit/round-2/RESPONSES.md","cut_body_sha256":h,"cut_title_not_taken":"stub domain -> stubdomain, no word removed, body uses stub domain; judged title kept"}]
c['final_from_last_round']="round-2 cut-body.md byte for byte; title = round-1 cut-title.txt, unchanged"
it['models']={"finding":"google/gemini-4-neon (advisory record)","verification_facts":"anthropic/claude-opus-5-5 (priority judge XEN-QI-PRIO-20261221)","text_round1":"anthropic/claude-opus-5-5 (lane model; prose_writer.py declined twice)","text_holdfix":"anthropic/claude-opus-5-5 (fresh session; folds copied by script from the live body)","council_critic":"openai/gpt-6.3-astra (rounds 1 and 2)"}
it['holdfix']={"hold":"verdicts/XEN-QI-1-edit.json 2026-12-21T08:37:32Z","fix":"Steps to reproduce gains one sentence with the after-run result and regression check, a Before fold (7 lines from the live trace 23 fold: M501_MEM read of the sys-net marker, overwrite with readback, dom0 read of the new value) and an After fold (10 lines from the live trace 33 fold: xen_version 4.19.6, PROBE_MAPPED=0 and NO_STALE_P2M_ALIAS_PASS from sys-usb-dm and sys-net-dm, 0% packet loss alive check, VERIFICATION-PASS). All 17 lines checked verbatim against the live body by script. Rest of the judged body unchanged apart from round-2 cuts.","style_check":"0 failures, 3 warnings (W12, W11, S6), answered in XEN-QI-W-1/NOTES.md"}
it['not_before']=''
json.dump(it,open(p+'.tmp','w'),indent=1,ensure_ascii=False); os.replace(p+'.tmp',p)
print('ok',h,os.path.getmtime(p)>os.path.getmtime(R+'/JUDGE-QUEUE/verdicts/XEN-QI-1-edit.json'))
print(it['title'])
