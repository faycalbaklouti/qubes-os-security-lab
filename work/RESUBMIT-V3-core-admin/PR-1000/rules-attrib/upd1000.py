
import json, os, re, time
Q='/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'; L='/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin'
p=Q+'/items/RESUBMIT-V3-core-admin-PR-1000-rules.json'
d=json.load(open(p))
d['models'] = json.load(open(L+'/PR-1000/rules-attrib/models1000.json'))
folder = L + '/proof-for-publish/QubesOS__qubes-core-admin__1000-r3'
d['proof_published_before'] = d['proof']
d['proof'] = folder + '/'
d['proof_author_lane'] = 'RESUBMIT-V3-core-admin'
n = d.get('notes') or ''
i = n.find(' Pipeline (models_step.py)')
if i >= 0: n = n[:i]
i = n.find(' Hold of 16 Dec 14:32Z answered')
if i >= 0: n = n[:i]
n += (' Hold of 16 Dec 14:32Z answered (lane, Claude Opus 5.5, finished by Claude Fable 5.1 after the lab-host outage of 15:20-16:54Z): models record filled from RESUBMIT-ATTRIB attribution.json (its entry for this PR, kept in PR-1000/rules-attrib/CONTEXT-attrib-r3.md section 3; the file itself is no longer on the lab host after the restore, only attribution-v1.json, and DEEP-ATTRIB.md names the same models), one key per step, no session or lane identifiers;'
      ' the proof page (lane copy of proofs/QubesOS__qubes-core-admin__1000-r3) has no model line of its own: models_step.py appends the per-step table from this record after proof_step.py republishes the folder and puts the permalink where body.md says PROOF_URL. The page gives the tree that ships (4a031e18) and says the 14 Dec live test ran the earlier form of commit 1 (tree f8a23152), which differs only in the comparison line; its commits.patch and ci.md are the revision\'s; merge-tests.txt added.'
      ' Body: only the proof link changed (PROOF_URL). Code, commits, tree and title unchanged. Plan: PR-1000/rules-attrib/PLAN.md; council /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-PR-1000-attrib rounds 1-3 (critic GPT 6.3 Astra), round 3 blocking; RESPONSES.md in each round and in PR-1000/rules-attrib/.'
      ' NEEDS AN ORCHESTRATOR DECISION (left as is): the plan critic asked in every round for a live re-run of the revised 4.3 package, and in round 3 for body changes beyond the proof link (verification narration in the visible text, "plus this change" for the earlier form, the CI sentence). The hold and the brief allow neither (the brief re-runs only if save() callers change behaviour; the hold says link only). Point 5, the assembled page and style-check, is a pipeline question: style-check counts model names in the table that models_step.py appends.')
d['notes'] = n
d['council_plan_attrib'] = {'record': '/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-PR-1000-attrib', 'rounds': 3, 'last_round': 'blocking', 'responses': '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin/PR-1000/rules-attrib/RESPONSES-round3.md'}
cr = list(d.get('council_record') or [])
for rd in ('round-1', 'round-2', 'round-3'):
    path = '/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-PR-1000-attrib/' + rd
    if path not in cr: cr.append(path)
d['council_record'] = cr
bp = d['body_file']; b = open(bp).read()
nb = re.sub(r'https://github\.com/faycalbaklouti/qubes-os-security-lab/blob/[0-9a-f]{40}/proofs/QubesOS__qubes-core-admin__1000-r3/README\.md', 'PROOF_URL', b)
assert nb.count('PROOF_URL') == 1, nb.count('PROOF_URL')
open(bp+'.tmp','w').write(nb); os.replace(bp+'.tmp', bp)
open(p+'.tmp','w').write(json.dumps(d, indent=1)+'\n'); os.replace(p+'.tmp', p)
print('updated', d['proof'], 'models keys', len(d['models']), 'council_record', len(d['council_record']))
