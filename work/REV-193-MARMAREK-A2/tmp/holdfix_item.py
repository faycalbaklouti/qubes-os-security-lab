import json, hashlib, shutil, time
L = '/srv/qubes-lab/runs/completion-20261212'
p = L + '/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-revision.json'
stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
shutil.copy2(p, L + '/REV-193-MARMAREK-A2/tmp-revision-item-before-holdfix-%s.json' % stamp)
it = json.load(open(p))

def sha(f):
    return hashlib.sha256(open(f, 'rb').read()).hexdigest()

for f in it['planned']:
    it['planned_sha256'][f.rsplit('/', 1)[1]] = sha(f)

it['council_record'] = [r for r in it['council_record'] if 'holdfix' not in r] + [
    L + '/COUNCIL/REV-193-MARMAREK-A2-holdfix (plan for the answer to the pre-judge hold of 16 Dec: round 1, RESULT blocking on 3 points that ask to restructure the body; choice A taken as the pre-judge asked, the 3 points left for the orchestrator, see notes and RESPONSES.md)',
]
it['models']['hold_fix'] = 'anthropic/claude-opus-5-5, lane REV-193-MARMAREK-A2, session 01a27db7 on aws2 (both missing RESPONSES.md files, PLAN.md hold-fix section, the three links pinned)'
it['models']['hold_fix_plan_review'] = 'openai/gpt-6.3-astra'
it['read_at'] = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())

note = (
    ' HOLD FIX (16 Dec, about 07:27Z, Claude Opus 5.5, session 01a27db7), answering the automatic pre-judge round 1:'
    ' (1) COUNCIL/REV-193-MARMAREK-A2-code/round-1/RESPONSES.md and COUNCIL/REV-193-MARMAREK-A2-body-r3/round-1/RESPONSES.md added.'
    ' They record the decisions taken when those rounds ran: code, no point asked for a change; body, the 14 cuts taken with "I reproduced this" restored'
    ' (security grounds), "may map it again" back to "then maps it again" (the case needs the map) and the skimmed sentence "A real X client using the'
    " qube's own GUI agent behaved the same way.\" deleted. (2) The proof link and both screenshot links in body.md now use tracker commit"
    ' 8abb59f5913f2e27279d0884cf280db6c7ec0003 instead of main (README byte-identical to proof-for-publish, README and both PNGs answer 200,'
    ' PNGs opened and checked). Nothing else changed: body.md 602e733b -> a905125c differs only in those three URL path segments;'
    ' code, tree acc76afa, bundle, title, commit message, proof README and reply are unchanged. style-check pr-body 0 FAIL, 1 WARN (S6 on the disclosure sentence).'
    ' FOR THE ORCHESTRATOR: the plan round for this fix (COUNCIL/REV-193-MARMAREK-A2-holdfix round 1, GPT 6.3 Astra) agreed with pinning the links'
    ' but blocked on 3 points that would reopen the body against the pre-judge\'s "changing nothing else": move the security-grounds sentence'
    ' ("I reproduced this...") and "Remapping 1 s later still gives a popup." out of the visible text; embed the screenshot pair in the bold spoiler'
    ' and split the trace fold into before, after and regression folds with commands; run a fresh independent review of the edited body.'
    " The lane's view is in RESPONSES.md: the first sentence is the required security grounds, and the folds follow the 15 Dec decisive-lines standard."
    ' These points are left open for the orchestrator to decide. Thread re-checked about 07:23Z: nothing newer than 4928925920 (the newer timeline'
    ' entries are our own tracker commits 4dcb7e1 and 8abb59f5); PR head 63761e0a, main 4d8c2519.'
)
it['notes'] = it['notes'].split(' HOLD FIX (16 Dec')[0] + note
json.dump(it, open(p + '.tmp', 'w'), indent=1, ensure_ascii=False)
open(p + '.tmp', 'a').write('\n')
import os
os.replace(p + '.tmp', p)
print(json.dumps(it['planned_sha256'], indent=1))
print(it['read_at'], len(it['notes']))
