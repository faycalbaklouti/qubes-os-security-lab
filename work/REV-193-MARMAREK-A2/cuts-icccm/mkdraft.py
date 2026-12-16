import json,hashlib,datetime
A='/srv/qubes-lab/runs/completion-20261212'
L=A+'/REV-193-MARMAREK-A2'
d=json.load(open(A+'/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-revision-icccm.json'))
staged=L+'/cuts-icccm/body-icccm.md'
sha=hashlib.sha256(open(staged,'rb').read()).hexdigest()
d['planned_sha256']['body-icccm.md']=sha
d['priority']='maintainer'
d['council_record'].append(A+'/COUNCIL/REV-193-MARMAREK-A2-icccm-cuts (plan for the orchestrator decision of 16 Dec 18:25Z to take the icccm-body round-3 cuts: round 1 blocking 4 (answered: no first-person verification line, exact-text review, embedded screenshots; commands rejected then), round 2 blocking 2 (answered: symptom first, commands plus the 13 must-keep PASS lines and the build log in folds), round 3 blocking 1 (answered: main reproducer counts attributed to run 1 with a fold); RESPONSES.md each; the round-3 fix is unreviewed until a granted round 4)')
d['council_last_round']=A+'/COUNCIL/REV-193-MARMAREK-A2-icccm-cuts/round-3'
d['plan']=d['plan']+' and '+L+'/cuts-icccm/PLAN-cuts-icccm.md (round-3 cuts)'
d['read_at']=datetime.datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ')
d['notes_cuts_20261216']=('Body: the icccm-body round-3 cut text with all 8 cuts taken, as the orchestrator decided at 18:25Z, plus the plan rounds\' changes: '
 'line 1 opens with the symptom and keeps the security grounds without first-person verification; the run-7 trace folds name their command; '
 'new plain folds quote run 1 (main reproducer), the 13 must-keep PASS lines and the build log; the taskbar screenshots are embedded. Title, tree 04b30a80, '
 'commits, bundle, patch, proof README r4 and the disclosure sentence are unchanged. Written by anthropic/claude-opus-5-5 (session 01a2801c). '
 'STAGED: before this draft goes into items/, a granted round 4 of REV-193-MARMAREK-A2-icccm-cuts must be clean, then copy cuts-icccm/body-icccm.md over body-icccm.md (sha '+sha[:8]+').')
w=d.get('written_by','')
d['written_by']=w+'; body revision taking the round-3 cuts and the icccm-cuts plan rounds: anthropic/claude-opus-5-5 (session 01a2801c)'
if isinstance(d.get('models'),dict):
    d['models']['body_cuts_revision_20261216']='anthropic/claude-opus-5-5 (session 01a2801c); plan reviews openai/gpt-6.3-astra (icccm-cuts r1-r3)'
import os
os.makedirs(L+'/queue-drafts',exist_ok=True)
json.dump(d,open(L+'/queue-drafts/REV-193-MARMAREK-A2-revision-icccm.json','w'),indent=1,ensure_ascii=False)
print('draft written', sha)
print('models' in d, type(d.get('models')).__name__)
