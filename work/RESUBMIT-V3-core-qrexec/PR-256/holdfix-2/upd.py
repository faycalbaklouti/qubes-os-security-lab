
import json,os
p='/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-qrexec-PR-256.json'
L='/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec'
C='/srv/qubes-lab/runs/completion-20261212/COUNCIL'
d=json.load(open(p))
d['title_file']=L+'/PR-256/title.txt'
for r in [C+'/RESUBMIT-V3-core-qrexec-PR-256-body-plan/round-1', C+'/RESUBMIT-V3-core-qrexec-PR-256-body/round-2']:
    if r not in d['council_record']: d['council_record'].append(r)
m=d['models']
m['review']=["Claude Opus 5.5 (CJ-256, 12 Dec, earlier body review; attribution.json)",
 "GPT 6.3 Astra (council plan round 1, shape rounds 2 and 3 of RESUBMIT-V3-core-qrexec-PR-256; prose rounds 1 and 2 of RESUBMIT-V3-core-qrexec-PR-256-body, cut and reader, body and title; text plan round 1 of RESUBMIT-V3-core-qrexec-PR-256-body-plan)"]
m['text']="Claude Fable 5.1 (prose_writer.py, first PR body), Claude Opus 5.5 (prose_writer.py, revision of sentence 1 to 2 and the new title for pre-judge hold 2; the writer gate answered on Opus 5.5), cuts by GPT 6.3 Astra (prose rounds 1 and 2), disclosure sentence, commit messages, text plan and proof README by Claude Opus 5.5 (this lane)"
d['notes']=d['notes']+" Hold 2 (16 Dec): sentence 1 no longer names policy_pending; the bug-1 paragraph was revised so the cause sentence carries the slot left in use; the Fixes lines now sit below the folds, above the disclosure; the title changed to title.txt (the old one named policy_pending and a bounds change this branch doesn't have). Text plan round 1 (RESUBMIT-V3-core-qrexec-PR-256-body-plan) was blocking, with 4 points answered in its RESPONSES.md; body round 2 (cut-only with reader, body and title) was clean. body.md and title.txt are byte for byte that round's cut-body.md and cut-title.txt. The proof link in the body stays the checked permalink at 0f1c6ba9, for the pipeline to repoint. Tree 561e65a3, bundle and commits unchanged. style-check: 0 failures, 1 WARN (the required disclosure sentence is long)."
json.dump(d,open(p+'.tmp','w'),indent=1,ensure_ascii=False); os.replace(p+'.tmp',p)
print('ok', d['title_file'], len(d['council_record']))
