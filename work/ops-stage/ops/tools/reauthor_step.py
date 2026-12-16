#!/usr/bin/env python3
"""Once per hold verdict, resume a finished lane whose items were held because a lanes4 lane with no transcript wrote them."""
import json
import subprocess
import sys

L = '/home/user/sec/ledger'
R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
HELD_FOR_AUTHORSHIP = r'''
import json, os, glob, re, sys
Q = sys.argv[1] if len(sys.argv) > 1 else '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
RUNS = os.path.dirname(Q)
lanes = {}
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
    reason = str(v.get('reason') or '')
    if v.get('decision') != 'hold' or not re.search(r'lanes4', reason) or not re.search(r'transcript|author', reason, re.I):
        continue
    marker = f'{RUNS}/{lane}/reauthor-{i}.requested'
    if not status.startswith(('done', 'blocked')) or os.path.getmtime(item) > os.path.getmtime(p):
        continue
    if os.path.exists(marker) and os.path.getmtime(marker) >= os.path.getmtime(p):
        continue
    lanes.setdefault(lane, []).append([i, reason])
print(json.dumps(lanes))
'''
NOTE = """# {lane}: write again the parts a lanes4 lane wrote

The pre-judge held these items for authorship only. Each reason, verbatim:

{reasons}

lanes4 can't be reached, and no backup holds its transcripts (the 15 Dec 17:30Z archive is cut off before its lanes4 part), so the earlier author can't be checked. Submitted code and text must be written by a Claude model, shown by a transcript, so write those parts again here:

1. Keep the behaviour, the tests and the commit layout (tests in their own commits). Read the current branch, the earlier lane's records and the maintainers' comments as the description of what the change must do, but write every changed line yourself in this session, with your own edits.
2. Run the repository's tests on each commit as its CI does, then the shape round (`council.py --kind shape`) on the new tree, and record `git rev-parse HEAD^{{tree}}`.
3. If the tree changed, re-run the end-to-end check the proof records on the new build and update the proof folder and FACTS.md. Rewrite a text only if a fact in it changed, through prose_writer.py and one cut-only prose round.
4. Update each queue item in place (new bundle, tree_hash, head_commit; `models` names this lane for what you wrote), say in DECISION.md why it was written again, then write STATUS done.
"""


def ssh(host, cmd, inp=None):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=180)


def main():
    lanes = json.loads(ssh('aws', 'python3 -', HELD_FOR_AUTHORSHIP).stdout or '{}')
    for lane, items in lanes.items():
        note = f'{L}/briefs/RESUME-{lane}-reauthor-auto.md'
        open(note, 'w').write(NOTE.format(lane=lane, reasons='\n\n'.join(f'- {i}: {reason}' for i, reason in items)))
        out = subprocess.run(['bash', f'{L}/remote_resume.sh', lane, 'anthropic/claude-opus-5-5', 'high', note],
                             capture_output=True, text=True, timeout=300)
        last = (out.stdout.strip().splitlines() or [out.stderr.strip()[:200]])[-1]
        if 'REMOTE-RESUMED' in last:
            ssh('aws', ' && '.join(f'touch {R}/{lane}/reauthor-{i}.requested' for i, _ in items))
        print(f'REAUTHOR {lane} items={",".join(i for i, _ in items)}: {last}', flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main())
