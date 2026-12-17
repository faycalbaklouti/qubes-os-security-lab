
import json,os
R="/srv/qubes-lab/runs/completion-20261212"
f=R+'/JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json'
d=json.load(open(f,encoding='utf-8'))
assert d['text_sha256']=='de38f03e9e148e43890a1dc26ad0363b4b38cdf2dc3a1ab2b9d95857469ddc6d'
d['text_sha256_with_placeholder']=d['text_sha256']
d['text_sha256']='db23e21121bfb19c31b4ef97969c757319f76864f4619b9994bb7750bcae70fc'
d['placeholder_original']=R+'/EXP-U56-F01-WRITER-A2/planned/xen-fred-eretu-mail.txt.with-placeholder-de38f03e'
d['proof_url']="https://github.com/faycalbaklouti/qubes-os-security-lab/blob/30df593d4b5621e0f37277967c9616f3d70324d6/proofs/xen__x86-fred-eretu-event-leak/README.md"
d['proof_published_commit']='30df593d4b5621e0f37277967c9616f3d70324d6'
d['council']['hold1_plan']={'round':1,'kind':'plan','path':R+'/COUNCIL/EXP-U56-F01-WRITER-A2-HOLD1/round-1','result':'clean','valid':1,'blocking':0,
  'critics':[{'model':'openai/gpt-6.3-astra','actual':'gpt-6.3-astra','state':'ok'}],'responses':True,'author':'anthropic/claude-opus-5-5','plan_file':R+'/EXP-U56-F01-WRITER-A2/PLAN.md'}
d['model_record']+=' Hold answer (17 Dec): plan and the one-line substitution by Claude Opus 5.5 (this lane), plan critique by GPT 6.3 Astra (COUNCIL/EXP-U56-F01-WRITER-A2-HOLD1 round 1, clean). The mail text and its Models used line are unchanged apart from the link.'
hold=('HOLD ANSWER 2026-12-17T01:18:50Z (hold by JQ-MAIL-XEN-U56-R, 15 Dec 23:15Z, "publish the proof page, replace PROOF_URL"): the page was already public. Tracker commit 30df593d4b56 ("findings: write up exp-u56", 16 Dec 00:48Z, after the hold) added proofs/xen__x86-fred-eretu-event-leak/, and it is an ancestor of origin/main eb0c11343e85. Its README.md is byte-identical to the council-approved one (sha256 9116687215bc..., = proof_readme_sha256), every file shared with the lane folder is identical, and the page also has the full serial logs the README promises. public_scan.py --path at origin/main gives 0 hits in 298 files; every README link resolves at 30df593; the raw README loads without login (HTTP 200, same sha256). It was not republished, because publish_proof.py would replace it with the lane folder, which lacks the serial logs. The mail changed in one line only: the token PROOF_URL (line 57, which the hold calls 56) became proof_url below. diff against the kept original shows exactly that line. New sha256 db23e211...; the old one is text_sha256_with_placeholder. style-check --kind mail --repo xen-project/xen on the final bytes: 0 failures, 1 warning (S6, Models used line). Rechecked 17 Dec: xen-devel 2026-12 runs to msg01283, and nothing after msg01173 is about FRED/ERETU. The newest XSA is 552 and none covers this. Jan Beulich is <email> in MAINTAINERS (msg00667), as in Cc. Plan round EXP-U56-F01-WRITER-A2-HOLD1 round 1: clean, answers in RESPONSES-EXP-U56-F01-WRITER-A2-HOLD1-round-1.md. docs/submissions.md gets its entry when the mail goes out. ')
d['notes']=hold+d['notes']
d['updated']='2026-12-17T01:18:50Z'
tmp=f+'.tmp'; json.dump(d,open(tmp,'w',encoding='utf-8'),ensure_ascii=False,indent=1); os.replace(tmp,f)
print('ok',d['updated'])
