#!/usr/bin/env python3
"""Once per hold verdict, resume a finished lane with its pre-judges' reasons, at most MAX_ROUNDS times per item.
Also starts the resumes the orchestrator granted (REQUESTS/<name>.json: lane, model, note, max_wait), each once."""
import glob
import json
import os
import re
import shlex
import subprocess
import sys
import time

import proof_step

L = '/home/user/sec/ledger'
R = '/srv/qubes-lab/runs/completion-20261212'
REQUESTS = f'{L}/resume-requests'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
MAX_ROUNDS = 2
GIVE_UP_AFTER = 4 * 3600
# A resume moves the lane's STATUS aside, and the pre-judge launcher skips the items of a lane without a done STATUS, so a
# granted resume waits until no queue item of the lane is still waiting for a pre-judge (or until its max_wait).
UNCLAIMED = r'''
import glob, json, os, sys
Q, lane = sys.argv[1], sys.argv[2]
waiting = []
for p in sorted(glob.glob(f'{Q}/items/*.json')):
    try:
        if json.load(open(p)).get('lane') != lane:
            continue
    except ValueError:
        continue
    i = os.path.basename(p)[:-5]
    if not any(os.path.exists(f'{Q}/{d}/{i}{s}') for d, s in (('prejudge', ''), ('verdicts', '.json'), ('held', '.md'), ('done', '.md'))):
        waiting.append(i)
print(json.dumps(waiting))
'''
HELD_ITEMS = r'''
import json, os, glob, re, sys
Q = sys.argv[1] if len(sys.argv) > 1 else '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
max_rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 2
RUNS = os.path.dirname(Q)
out = {'lanes': {}, 'orchestrator': [], 'limit': []}
for p in sorted(glob.glob(f'{Q}/verdicts/*.json')):
    i = os.path.basename(p)[:-5]
    item = f'{Q}/items/{i}.json'
    if not os.path.exists(item) or any(os.path.exists(f'{Q}/{d}/{i}.md') for d in ('held', 'done')):
        continue
    try:
        v = json.load(open(p)); lane = json.load(open(item)).get('lane') or ''
        status = open(f'{RUNS}/{lane}/STATUS').readline().strip().lower()
    except (ValueError, OSError):
        continue
    if v.get('decision') != 'hold' or not status.startswith(('done', 'blocked')) or os.path.getmtime(item) > os.path.getmtime(p):
        continue
    reason = str(v.get('reason') or '')
    kind = 'reauthor' if re.search(r'lanes4|aws4', reason) and re.search(r'transcript|author', reason, re.I) else 'fix'
    noted = f'{RUNS}/{lane}/holds-orchestrator-{i}.noted'
    decisions = f'{RUNS}/{lane}/ORCHESTRATOR-DECISIONS.md'
    decided = [ln.strip() for ln in (open(decisions).read().splitlines() if os.path.exists(decisions) else []) if i in ln]
    if kind == 'fix' and re.search(r'orchestrator', reason, re.I) and not (decided and os.path.getmtime(decisions) >= os.path.getmtime(p)):
        if not (os.path.exists(noted) and os.path.getmtime(noted) >= os.path.getmtime(p)):
            open(noted, 'w').close()
            tag_question = bool(re.search(r'\[(bug|sec|perf|feat):(low|mid|high)\]|\btag\b|\bpriority', reason, re.I))
            target = json.load(open(item)).get('target') or ''
            out['orchestrator'].append([i, lane, reason, target if tag_question else ''])
        if not re.search(r'\b[Ll]ane [A-Z][A-Za-z0-9-]+ (should|must|needs)', reason):
            continue
    if decided:
        reason += ' The orchestrator decided (' + decisions + '): ' + ' '.join(decided)
    markers = sorted(glob.glob(f'{RUNS}/{lane}/holdfix-{i}-*.requested'))
    if any(os.path.getmtime(m) >= os.path.getmtime(p) for m in markers):
        continue
    # An orchestrator decision written after this hold buys one round past the automatic ones (16 Dec: otherwise a decision
    # on a twice-held item waited for a manual resume, which delayed replies to maintainers' reviews).
    fresh_decision = bool(decided) and os.path.getmtime(decisions) >= os.path.getmtime(p)
    if len(markers) >= max_rounds and not fresh_decision:
        if not (os.path.exists(noted) and os.path.getmtime(noted) >= os.path.getmtime(p)):
            open(noted, 'w').close()
            out['limit'].append([i, lane, reason])
        continue
    out['lanes'].setdefault(lane, []).append([i, kind, reason, len(markers) + 1])
print(json.dumps(out))
'''
FIX = """The pre-judges held these items. Each reason, verbatim:

{reasons}

Fix each point the way the judge asks, following your brief and the current standards: PLAN.md and a `--kind plan` round before you change a text, the title in the prose round, every claim visible on the page it links, the `models` record complete with one key per step, tests in their own commits. Don't publish model lists or post anything. If a point needs a decision only the orchestrator can make, say so in the item's notes and leave that point.
"""
REAUTHOR = """The pre-judges held these items for authorship: a lanes4 lane wrote part of them, and no transcript of it exists (lanes4 can't be reached, and the 15 Dec 17:30Z backup is cut off before its lanes4 part). Each reason, verbatim:

{reasons}

Submitted code and text must be written by a Claude model, shown by a transcript, so write those parts again here. Keep the behaviour, the tests and the commit layout (tests in their own commits); read the current branch, the earlier lane's records and the maintainers' comments as the description of what the change must do, but write every changed line yourself in this session. Run the repository's tests on each commit as its CI does, then the shape round (`council.py --kind shape`) on the new tree and record `git rev-parse HEAD^{{tree}}`. If the tree changed, re-run the end-to-end check the proof records and update the proof folder and FACTS.md; rewrite a text only if a fact in it changed, through prose_writer.py and one cut-only prose round. Say in DECISION.md why the code was written again, and name this lane in `models` for what you wrote.
"""
CLOSE = "Then update each item file in place (the pipeline judges an item again once its file is newer than its hold) and write STATUS done.\n"


def ssh(host, cmd, inp=None):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=180)


def note_for(lane, items):
    parts = [f'# {lane}: answer the pre-judges\' holds\n']
    for kind, text in (('reauthor', REAUTHOR), ('fix', FIX)):
        mine = [f'- {i} (automatic round {n}): {reason}' for i, k, reason, n in items if k == kind]
        if mine:
            parts.append(text.format(reasons='\n\n'.join(mine)))
    return '\n'.join(parts + [CLOSE])


def ask_priority_judge(item, target, reason):
    # A target has a number only when everything after its '#' is digits. Any other target (a new issue or PR) gets a judge
    # of its own, named after its item.
    repo, _, number = target.partition('#')
    number = number if number.isdigit() else ''
    name = f"PRIORITY-{repo.split('/', 1)[-1]}-{number or item}"
    if ssh('aws', f'test -e {shlex.quote(f"{R}/{name}/VERDICT.md")} || test -e {shlex.quote(f"{R}/{name}/STATUS")}').returncode == 0:
        return f'{name} exists'
    # Older verdicts use other folder names (PRIORITY-11318): a verdict that names this item, this owner/repo#number or its
    # issue or PR URL, or a bare repo#number with no name character or '/' before it, and no digit after the number,
    # already decided it. A repository alone never counts (17 Dec: a verdict on qubes-issues#11318 counted for a new issue).
    def literal(text):
        return re.sub(r'[.\[\\()*+?{|^$]', r'\\\g<0>', text)
    edge = '(^|[^A-Za-z0-9_.-])'
    words = [edge + literal(item) + '([.](json|md))?[.]?([^A-Za-z0-9_.-]|$)']
    if number:
        words.append(f"(^|[^A-Za-z0-9_./-]){literal(repo.split('/', 1)[-1])}#{number}([^0-9]|$)")
        if '/' in repo:
            words += [f'{edge}{literal(repo)}#{number}([^0-9]|$)', f'{edge}{literal(repo)}/(issues|pull)/{number}([^0-9]|$)']
    pattern = shlex.quote('|'.join(words))
    covered = ssh('aws', f"grep -l -E -e {pattern} {R}/PRIORITY-*/VERDICT.md 2>/dev/null | head -n 1").stdout.strip()
    if covered:
        return f'already decided in {covered}'
    brief = f'{L}/briefs/{name}.remote.md'
    body = open(f'{L}/briefs/PRIORITY.template.md').read()
    for key, value in (('{NAME}', name), ('{TARGET}', target), ('{ITEM}', item), ('{REASON}', reason)):
        body = body.replace(key, value)
    open(brief, 'w').write(open(f'{L}/briefs/REMOTE-LANE-HEADER.md').read() + body)
    env = dict(os.environ, LANE_HOST='aws2')
    env.pop('WRITER_LANE', None)
    env.pop('PROSE_WRITER_LANE', None)
    out = subprocess.run(['bash', f'{L}/remote_lane.sh', name, 'ai-gateway/gemini/gemini-4-carbon', 'high', brief],
                         capture_output=True, text=True, timeout=240, env=env)
    return (out.stdout.strip().splitlines() or [out.stderr.strip()[:200]])[-1]


# The proof step holds an item whose proof README its authorship check can't trace to a Claude transcript (it was written
# by an earlier lane whose transcript is gone). Its own lane rewrites the README and names itself; the proof step then
# checks again and releases the hold by itself. Only proof_step.py's own whole record counts (its AUTHORSHIP_HOLD): a
# hold with a hand-written part too waits for whoever wrote that part.
PROOF_AUTHORSHIP = proof_step.AUTHORSHIP_HOLD + r'''
import glob, json, os, sys
Q = sys.argv[1]
RUNS = os.path.dirname(Q)
out = {}
for p in sorted(glob.glob(f'{Q}/held/RESUBMIT-V3-*.md')):
    i = os.path.basename(p)[:-3]
    text = open(p).read()
    if not authorship_hold(i, text):
        continue
    try:
        lane = json.load(open(f'{Q}/items/{i}.json')).get('lane') or ''
        status = open(f'{RUNS}/{lane}/STATUS').readline().strip().lower()
    except (OSError, ValueError):
        continue
    marker = f'{RUNS}/{lane}/proof-rewrite-{i}.requested'
    if status.startswith(('done', 'blocked')) and not (os.path.exists(marker) and os.path.getmtime(marker) >= os.path.getmtime(p)):
        out.setdefault(lane, []).append(i)
print(json.dumps(out))
'''
PROOF_REWRITE = """The proof step held these items before publishing their proof pages: each proof README was written by an earlier lane
whose transcript isn't on aws2, so its authorship check can't confirm a Claude model wrote it:

{items}

For each: write the proof README again in this session, every section from your FACTS.md and the logs it cites, in your own
words; keep every trace and log excerpt byte for byte and every link valid; don't copy the old README's prose. Then set
`"proof_author_lane": "{lane}"` (only the lane name) in its queue item and add one sentence to its notes saying the README
was rewritten in this session. The proof step then checks the README against your transcript, releases the hold by itself
and publishes the page. Don't change the code, the bundle or the body.
"""


def proof_rewrites():
    found = json.loads(ssh('aws', f'python3 - {R}/JUDGE-QUEUE', PROOF_AUTHORSHIP).stdout or '{}')
    for lane, items in found.items():
        note = f'{L}/briefs/RESUME-{lane}-proof-readme-auto.md'
        open(note, 'w').write(f"# {lane}: rewrite the held proof READMEs\n\n" + PROOF_REWRITE.format(
            items='\n'.join(f'- {i}' for i in items), lane=lane) + CLOSE)
        out = subprocess.run(['bash', f'{L}/remote_resume.sh', lane, 'ai-gateway-anthropic/claude-sonnet-5-6', 'high', note],
                             capture_output=True, text=True, timeout=300, stdin=subprocess.DEVNULL)
        last = (out.stdout.strip().splitlines() or [out.stderr.strip()[:200]])[-1]
        if 'REMOTE-RESUMED' in last:
            ssh('aws', ' && '.join(f'touch {R}/{lane}/proof-rewrite-{i}.requested' for i in items))
        print(f'HOLDS-PROOF-README {lane} items={",".join(items)}: {last}', flush=True)


def granted_resumes(now=None):
    now = now or time.time()
    for path in sorted(glob.glob(f'{REQUESTS}/*.json')):
        done, gave_up = path[:-5] + '.done', path[:-5] + '.gaveup'
        if os.path.exists(done) or os.path.exists(gave_up):
            continue
        req = json.load(open(path))
        age = now - os.path.getmtime(path)
        check = ssh('aws', f'python3 - {R}/JUDGE-QUEUE {req["lane"]}', UNCLAIMED)
        if check.returncode != 0 or (json.loads(check.stdout or '[]') and age < req.get('max_wait', 3600)):
            continue
        out = subprocess.run(['bash', f'{L}/remote_resume.sh', req['lane'], req['model'], 'high', req['note']],
                             capture_output=True, text=True, timeout=300, stdin=subprocess.DEVNULL)
        last = (out.stdout.strip().splitlines() or [out.stderr.strip()[:200]])[-1]
        if 'REMOTE-RESUMED' in last:
            open(done, 'w').write(last + '\n')
            print(f'HOLDS-GRANTED-RESUME {req["lane"]}: {last}', flush=True)
        elif age >= GIVE_UP_AFTER:
            open(gave_up, 'w').write(last + '\n')
            print(f'HOLDS-GRANTED-GAVE-UP {req["lane"]} after {GIVE_UP_AFTER // 3600} hours: {last}', flush=True)


def main():
    found = json.loads(ssh('aws', f'python3 - {R}/JUDGE-QUEUE {MAX_ROUNDS}', HELD_ITEMS).stdout or '{}')
    for i, lane, reason, target in found.get('orchestrator', []):
        print(f'HOLDS-ORCHESTRATOR {i} (lane {lane}): {reason[:300]}', flush=True)
        if target:
            print(f'HOLDS-PRIORITY {i} {target}: {ask_priority_judge(i, target, reason)}', flush=True)
    for i, lane, reason in found.get('limit', []):
        print(f'HOLDS-LIMIT {i} (lane {lane}) after {MAX_ROUNDS} automatic rounds: {reason[:300]}', flush=True)
    for lane, items in found.get('lanes', {}).items():
        note = f'{L}/briefs/RESUME-{lane}-holds-auto.md'
        open(note, 'w').write(note_for(lane, items))
        out = subprocess.run(['bash', f'{L}/remote_resume.sh', lane, 'ai-gateway-anthropic/claude-sonnet-5-6', 'high', note],
                             capture_output=True, text=True, timeout=300)
        last = (out.stdout.strip().splitlines() or [out.stderr.strip()[:200]])[-1]
        if 'REMOTE-RESUMED' in last:
            ssh('aws', ' && '.join(f'touch {R}/{lane}/holdfix-{i}-{n}.requested' for i, _, _, n in items))
        print(f'HOLDS-RESUME {lane} items={",".join(f"{i}:{k}" for i, k, _, _ in items)}: {last}', flush=True)
    proof_rewrites()
    granted_resumes()
    return 0


if __name__ == '__main__':
    sys.exit(main())
