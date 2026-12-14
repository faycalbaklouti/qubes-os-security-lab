#!/usr/bin/env python3
import fcntl
import json
import re
import subprocess
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
Q = f'{R}/JUDGE-QUEUE'
PUBLISH = '/tmp/opencode/completion-20261212/publish_and_push.py'
PROOF_LOCK = '/tmp/opencode/completion-20261212/.proof_step.lock'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
POST_KINDS = ('comment', 'reply', 'issue-edit', 'new-issue', 'new-pr', 'pr-revision', 'pr-keep', 'pr-body-edit')
PLACEHOLDERS = ('<PROOF_URL>', 'PROOF_PERMALINK', 'TRACKER_PROOF_URL', 'PROOF_URL', '<PROOF>')
FOLDER_RE = re.compile(r'(/srv/qubes-lab/runs/completion-20261212/[A-Za-z0-9._-]+/proof-for-publish/([A-Za-z0-9._-]+))/?')

LIST = r'''
import glob, json, os
Q = "%s"
R = "%s"
out = []
for p in sorted(glob.glob(Q + "/items/*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(Q + "/" + d + "/" + i + s) for d, s in (("held", ".md"), ("done", ".md"), ("claimed", ""), ("prejudge", ""))):
        continue
    try:
        d = json.load(open(p))
    except ValueError:
        continue
    proof = str(d.get("proof") or "")
    lane = d.get("lane") or ""
    if d.get("kind") not in %r or "/proof-for-publish/" not in proof or proof.startswith("http"):
        continue
    try:
        if not open(R + "/" + lane + "/STATUS").readline().strip().lower().startswith("done"):
            continue
    except OSError:
        continue
    out.append(i)
print(json.dumps(out))
''' % (Q, R, POST_KINDS)

GEMINI_CHECK = r'''
import glob, json, os, sys
lane, mtime = sys.argv[1], float(sys.argv[2])
cur_gem = 0
last_gem_end = 0.0
cur_path = f"/srv/lanes/{lane}/out.jsonl"
for f in sorted(glob.glob(f"/srv/lanes/{lane}/attempt-*/out.jsonl")) + ([cur_path] if os.path.exists(cur_path) else []):
    is_cur = (f == cur_path)
    for line in open(f, "rb"):
        if b"message_end" not in line or b"gemini" not in line:
            continue
        try:
            m = json.loads(line).get("message") or {}
        except ValueError:
            continue
        if m.get("role") == "assistant" and "gemini" in (m.get("model") or "") and m.get("stopReason") != "error":
            ts = (m.get("timestamp") or 0) / 1000.0
            if ts > last_gem_end:
                last_gem_end = ts
            if is_cur:
                cur_gem += 1
if cur_gem > 0:
    print(f"FAIL final attempt has {cur_gem} Gemini turns")
elif last_gem_end > 0 and mtime <= last_gem_end + 120:
    print(f"FAIL file mtime {int(mtime)} is not after last Gemini turn {int(last_gem_end)}")
else:
    print("OK")
'''

REWRITE = r'''
import hashlib, json, os, sys
args = json.load(sys.stdin)
item_path, url, sha, files, placeholders, lane_dir = (args[k] for k in ("item", "url", "sha", "files", "placeholders", "lane_dir"))
changed = []
for f in files:
    if not f.startswith(lane_dir + "/") or not os.path.isfile(f) or not f.endswith((".md", ".txt")):
        continue
    t = open(f, encoding="utf-8").read()
    n = t
    for ph in placeholders:
        n = n.replace(ph, url)
    n = n.replace("TRACKER_SHA", sha)
    if n != t:
        open(f + ".tmp", "w", encoding="utf-8").write(n)
        os.replace(f + ".tmp", f)
        changed.append([f, hashlib.sha256(n.encode()).hexdigest()])
d = json.load(open(item_path))
d["proof_published_from"] = d.get("proof")
d["proof"] = url
d["proof_placeholders_replaced"] = changed
json.dump(d, open(item_path + ".tmp", "w"), indent=1)
os.replace(item_path + ".tmp", item_path)
print(json.dumps(changed))
'''


def ssh(host, cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=timeout)


def hold(i, why):
    ssh('aws', f'cat > {Q}/held/{i}.md', inp=f'# {i}: held\n\n- Reason (proof_step.py): {why}\n')
    print(f'PROOF-HELD {i}: {why}', flush=True)


def publish(i):
    item = json.loads(ssh('aws', f'cat {Q}/items/{i}.json').stdout)
    if str(item.get('proof') or '').startswith('http'):
        return
    m = FOLDER_RE.search(str(item.get('proof')))
    if not m:
        return hold(i, 'proof names no proof-for-publish folder')
    folder, name = m.group(1), m.group(2)
    readme_info = ssh('aws', f'stat -c %Y {folder}/README.md 2>/dev/null; head -n 5 {folder}/README.md 2>/dev/null').stdout
    readme_lines = readme_info.splitlines()
    if not readme_lines or not readme_lines[0].isdigit():
        return hold(i, f'{folder}/README.md is missing')
    readme_mtime, readme = readme_lines[0], '\n'.join(readme_lines[1:])
    lane = item.get('lane') or ''
    author_lane = item.get('proof_author_lane') or lane
    rhost = subprocess.run(['bash', '/home/user/sec/ledger/lane_host.sh', author_lane], capture_output=True, text=True).stdout.strip() or 'aws2'
    gchk = ssh(rhost, f'python3 - {author_lane} {readme_mtime}', GEMINI_CHECK).stdout.strip()
    if gchk != 'OK':
        return hold(i, f'lane {author_lane} on {rhost}: {gchk}; its proof README needs a Claude pass '
                       f'(a Claude lane rewrites it and sets "proof_author_lane") before it is published')
    title = next((ln.lstrip('# ').strip() for ln in readme.splitlines() if ln.startswith('#')), name)
    target = str(item.get('target') or name).split(' ')[0]
    row = f'| {target} | {title.replace("|", "/")} | see README | [README.md]({name}/README.md) |'
    p = subprocess.run(['python3', PUBLISH, '--src', folder, '--name', name, '--row', row,
                        '--msg', f'proofs: add {name} (proof for {target})'], capture_output=True, text=True, timeout=1800)
    out = p.stdout + p.stderr
    url = next((ln.split('=', 1)[1] for ln in out.splitlines() if ln.startswith('README=')), '')
    sha = next((ln.split('=', 1)[1] for ln in out.splitlines() if ln.startswith('TRACKER_SHA=')), '')
    if p.returncode != 0 or not url:
        return hold(i, 'publish_and_push.py failed: ' + out.strip()[-300:].replace('\n', ' | '))
    files = [f for f in (item.get('planned') or []) if isinstance(f, str)] + [item.get(k) for k in ('body_file', 'reply_file', 'title_file') if item.get(k)]
    args = {'item': f'{Q}/items/{i}.json', 'url': url, 'sha': sha, 'files': files,
            'placeholders': list(PLACEHOLDERS), 'lane_dir': f'{R}/{lane}'}
    rw = ssh('aws', f'python3 -c {shell_quote(REWRITE)}', inp=json.dumps(args))
    if rw.returncode != 0:
        return hold(i, 'published, but updating the item failed: ' + rw.stderr.strip()[-300:])
    print(f'PROOF-PUBLISHED {i} {url} replaced={rw.stdout.strip()[:200]}', flush=True)


def shell_quote(s):
    return "'" + s.replace("'", "'\"'\"'") + "'"


def main():
    with open(PROOF_LOCK, 'w') as lf:
        fcntl.flock(lf, fcntl.LOCK_EX)
        for i in json.loads(ssh('aws', 'python3 -', LIST).stdout or '[]'):
            try:
                publish(i)
            except Exception as err:
                print(f'PROOF-FAIL {i}: {type(err).__name__}: {err}', flush=True)


if __name__ == '__main__':
    sys.exit(main())
