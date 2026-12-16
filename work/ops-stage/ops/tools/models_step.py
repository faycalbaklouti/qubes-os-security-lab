#!/usr/bin/env python3
"""Before a rework item's pre-judge, list the models of each step on the proof page it links (user, 15 Dec: "One sentence +
proof page"), from the item's `models` record, and point the item's proof links at that tracker commit."""
import fcntl
import hashlib
import json
import os
import re
import shlex
import subprocess
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
Q = f'{R}/JUDGE-QUEUE'
TRACKER = '/srv/qubes-lab/tracker'
LOCK = '/tmp/opencode/completion-20261212/.tracker.lock'
GATE = '/tmp/opencode/completion-20261212/gate_push.py'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
PROOF = re.compile(r'https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree|raw)/[0-9a-f]{7,40}/proofs/([\w.-]+)/')
UNDO = f'cd {TRACKER} && git reset -q --hard HEAD && git clean -q -fd'
READY_ITEMS = r'''
import hashlib, json, os, glob, re, subprocess
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"; R = "/srv/qubes-lab/runs/completion-20261212"
TRACKER = "/srv/qubes-lab/tracker"
out = []
for p in sorted(glob.glob(Q + "/items/RESUBMIT-V3-*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(f"{Q}/{d}/{i}{s}") for d, s in (("held", ".md"), ("done", ".md"), ("claimed", ""))):
        continue
    try:
        it = json.load(open(p)); status = open(f"{R}/{it.get('lane')}/STATUS").readline().strip().lower()
        verdict = json.load(open(f"{Q}/verdicts/{i}.json")) if os.path.exists(f"{Q}/verdicts/{i}.json") else None
    except (ValueError, OSError):
        continue
    # A judge that ran before the table existed held the item for it; list it now so the requeue step sends it back.
    if verdict is not None and (verdict.get("decision") != "hold" or "models_step.py" in str(it.get("notes") or "")):
        continue
    if verdict is None and os.path.exists(f"{Q}/prejudge/{i}"):
        continue
    # Listed already and nothing changed since: neither its record nor its proof folder's newest commit (16 Dec: an item
    # waiting on another was listed again every pass, and a sibling item's republish of the folder must still repoint it).
    if verdict is None and it.get("models_listed"):
        m = re.search(r"/proofs/([\w.-]+)/", str(it.get("proof") or ""))
        head = subprocess.run(["git", "-C", TRACKER, "log", "-1", "--format=%H", "origin/main", "--", "proofs/%s/" % m.group(1)],
                              capture_output=True, text=True).stdout.strip() if m else ""
        if it["models_listed"] == hashlib.sha256((json.dumps(it.get("models"), sort_keys=True) + head).encode()).hexdigest():
            continue
    if status.startswith(("done", "blocked")) and isinstance(it.get("models"), dict) and str(it.get("proof", "")).startswith("http"):
        out.append(i)
print(json.dumps(out))
'''


# The models record of the item that owns a target's body (PR or issue) and links the same proof folder; a not yet
# delivered one wins over a delivered one, then the newest.
MAIN_MODELS = r'''
import json, os, glob, sys
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
target, folder = sys.argv[1], sys.argv[2]
best = None
for p in glob.glob(Q + "/items/*.json"):
    try:
        it = json.load(open(p))
    except ValueError:
        continue
    if it.get("target") != target or it.get("kind") not in ("pr-revision", "pr-keep", "pr-body-edit", "issue-edit", "body-edit", "new-pr", "new-issue"):
        continue
    if not isinstance(it.get("models"), dict) or f"/proofs/{folder}/" not in str(it.get("proof") or ""):
        continue
    rank = (not os.path.exists(Q + "/done/" + os.path.basename(p)[:-5] + ".md"), os.path.getmtime(p))
    if best is None or rank > best[0]:
        best = (rank, it["models"])
print(json.dumps(best[1] if best else None))
'''


def ssh(host, cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, encoding='utf-8', timeout=timeout)


def as_text(value):
    if isinstance(value, list):
        return ', '.join(as_text(v) for v in value)
    if isinstance(value, dict):
        return '; '.join(f'{k.replace("_", " ")}: {as_text(v)}' for k, v in value.items())
    return str(value)


def models_section(target, models):
    rows = '\n'.join(f'| {step.replace("_", " ")} | {as_text(model).replace("|", "/")} |' for step, model in models.items())
    return (f'<!-- models: {target} -->\n## Models used for each step of {target}\n\n'
            "From the lanes' transcripts and records, refusal fallbacks included.\n\n| Step | Model |\n|---|---|\n"
            f'{rows}\n<!-- /models: {target} -->\n')


def with_section(readme, target, block):
    start, end = f'<!-- models: {target} -->', f'<!-- /models: {target} -->\n'
    if start in readme and end in readme:
        return readme[:readme.index(start)] + block + readme[readme.index(end) + len(end):]
    return readme.rstrip('\n') + '\n\n' + block


def repoint(text, folder, sha):
    return re.sub(rf'(https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree|raw)/)[0-9a-f]{{7,40}}(/proofs/{re.escape(folder)}/)',
                  rf'\g<1>{sha}\g<2>', text)


def list_models(item_ids):
    """One tracker push for every changed proof page, then each item points at it. Returns True when a push of several
    items failed, so the caller can retry them one by one and isolate the page the gate refuses."""
    ready = []
    for item_id in item_ids:
        item = json.loads(ssh('aws', f'cat {Q}/items/{item_id}.json').stdout)
        m = PROOF.search(item.get('proof', ''))
        if m:
            ready.append((item_id, item, m.group(1)))
        else:
            print(f'MODELS-SKIP {item_id}: proof is not a tracker proof page', flush=True)
    if not ready:
        return False
    with open(LOCK, 'w') as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        if ssh('aws', f'cd {TRACKER} && git status --porcelain').stdout.strip():
            print('MODELS-SKIP: tracker checkout has uncommitted changes', flush=True)
            return False
        ssh('aws', f'cd {TRACKER} && git fetch -q origin && git merge -q --ff-only origin/main')
        listed, changed = [], []
        for item_id, item, folder in ready:
            readme_path = f'{TRACKER}/proofs/{folder}/README.md'
            readme = ssh('aws', f'cat {readme_path}').stdout
            if not readme:
                print(f'MODELS-SKIP {item_id}: {folder}/README.md is not in the tracker', flush=True)
                continue
            models = item['models']
            if item.get('kind') in ('comment', 'reply'):
                # The table describes the PR or issue; a comment names its models in its own closing line, so it must not
                # replace the table of the item that owns the body (16 Dec: qubes-manager#488, core-agent-linux#712).
                owner = ssh('aws', f"python3 - {shlex.quote(item['target'])} {shlex.quote(folder)}", MAIN_MODELS).stdout.strip()
                models = json.loads(owner or 'null') or models
            new = with_section(readme, item['target'], models_section(item['target'], models))
            if new != readme:
                ssh('aws', f'cat > {readme_path}', inp=new)
                changed.append(item['target'])
            listed.append((item_id, item, folder))
        if changed:
            what = ', '.join(changed) if len(changed) <= 3 else f'{len(changed)} items'
            g = subprocess.run(['python3', GATE, f'proofs: list the models for each step of {what}'], capture_output=True, text=True,
                               timeout=1200, env=dict(os.environ, TRACKER_LOCK_HELD='1'))
            if 'PUSHED_COMMIT' not in g.stdout + g.stderr:
                ssh('aws', UNDO)
                error = (g.stdout + g.stderr).strip()[-300:].replace('\n', ' | ')
                if len(listed) > 1:
                    print(f'MODELS-BATCH-FAIL {len(listed)} items: gate push failed, retrying one by one: {error}', flush=True)
                    return True
                print(f'MODELS-FAIL {listed[0][0]}: gate push failed: {error}', flush=True)
                return False
        # The newest commit that touched any file of the folder: a later commit may add files without touching the README.
        shas = {folder: ssh('aws', f'cd {TRACKER} && git log -1 --format=%H origin/main -- proofs/{folder}/').stdout.strip()
                for _, _, folder in listed}
        # Still under the lock, so no other publish lands between the commit read above and the links written here.
        for item_id, _item, folder in listed:
            print(point_at(item_id, folder, shas[folder]), flush=True)
    return False


def point_at(item_id, folder, sha):
    if not re.fullmatch(r'[0-9a-f]{40}', sha):
        return f'MODELS-FAIL {item_id}: no tracker commit found for {folder}'
    # Read the item again: its lane or another step may have changed it since it was listed, and only the proof link,
    # the body hash and the note are ours to change.
    item = json.loads(ssh('aws', f'cat {Q}/items/{item_id}.json').stdout)
    for key in ('body_file', 'reply_file'):
        if not item.get(key):
            continue
        current = ssh('aws', f'cat {item[key]}')
        if current.returncode or not current.stdout:
            return f'MODELS-FAIL {item_id}: could not read {item[key]}'
        if repoint(current.stdout, folder, sha) != current.stdout:
            ssh('aws', f'cat > {item[key]}', inp=repoint(current.stdout, folder, sha))
        if key == 'body_file' and 'body_sha256' in item:
            item['body_sha256'] = hashlib.sha256(repoint(current.stdout, folder, sha).encode()).hexdigest()
    item['proof'] = repoint(item['proof'], folder, sha)
    note = (f' Pipeline (models_step.py): the proof page lists the models for each step (tracker {sha[:12]}); the proof links in '
            'the texts now point at that commit, and nothing else changed.')
    if note not in (item.get('notes') or ''):
        item['notes'] = (item.get('notes') or '') + note
    item['models_listed'] = hashlib.sha256((json.dumps(item.get('models'), sort_keys=True) + sha).encode()).hexdigest()
    ssh('aws', f'cat > {Q}/items/{item_id}.json', inp=json.dumps(item, indent=1) + '\n')
    return f'MODELS-LISTED {item_id} {folder} {sha[:12]}'


def main(argv):
    ids = argv[1:] or json.loads(ssh('aws', 'python3 -', READY_ITEMS).stdout or '[]')
    if list_models(ids):
        for item_id in ids:
            list_models([item_id])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
