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
POST_KINDS = ('comment', 'reply', 'comment-edit', 'issue-edit', 'body-edit', 'new-issue', 'new-pr', 'pr-revision', 'pr-keep', 'pr-body-edit', 'mail',
              'close-with-comment', 'pr-withdraw')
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
        if not open(R + "/" + lane + "/STATUS").readline().strip().lower().startswith(("done", "blocked")):
            continue
    except OSError:
        continue
    out.append(i)
print(json.dumps(out))
''' % (Q, R, POST_KINDS)

# Some lanes write the permalink with its placeholder (".../blob/TRACKER_SHA/proofs/<name>/README.md") instead of the local
# folder; such a folder was never published. Point the item back at its local folder, so LIST picks it up.
NORMALIZE = r'''
import glob, json, os, re
Q = "%s"
R = "%s"
for p in sorted(glob.glob(Q + "/items/*.json")):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(Q + "/" + d + "/" + i + s) for d, s in (("held", ".md"), ("done", ".md"), ("claimed", ""), ("prejudge", ""))):
        continue
    try:
        d = json.load(open(p))
    except ValueError:
        continue
    proof = str(d.get("proof") or "")
    m = re.search(r"/proofs/([A-Za-z0-9._-]+)/", proof)
    if not (proof.startswith("http") and re.search(r"TRACKER_SHA|PROOF_URL|PROOF_BASE", proof) and m):
        continue
    local = R + "/" + (d.get("lane") or "") + "/proof-for-publish/" + m.group(1)
    if os.path.isfile(local + "/README.md"):
        d["proof"] = local
        json.dump(d, open(p + ".tmp", "w"), indent=1)
        os.replace(p + ".tmp", p)
        print(i)
''' % (Q, R)

GEMINI_TEXT_CHECK = open('/home/user/sec/ledger/gemini_text_check.py').read()

# The one record hold() writes for an authorship hold, as a whole: a hold with anything else in it (a hand-written hold
# added below it, as on the core-admin 1015 item, or a note or a second reason typed into its line) is not this step's to
# release or to send back for a rewrite. Its check result is one of the two FAIL lines gemini_text_check.py prints, each
# naming the lane it checked (a change to those lines there must come here too), or "authorship check failed" when the
# check printed nothing. Every script that selects or moves such holds (HELD_AUTHORSHIP, RELEASE, holds_step.py's
# PROOF_AUTHORSHIP) starts with it.
AUTHORSHIP_HOLD = r'''
import re
def authorship_hold(i, text):
    m = re.fullmatch(r'# (\S+): held\n\n- Reason \(proof_step\.py\): lane ([A-Za-z0-9._-]+) on [A-Za-z0-9._-]+: (?:authorship check failed'
                     r'|FAIL no transcript of \2 on this host, so its authorship cannot be checked'
                     r'|FAIL [1-9][0-9]* of [1-9][0-9]* lines appear in text a Gemini model wrote in \2); '
                     r'its proof README needs a Claude pass \(a Claude lane rewrites it and sets "proof_author_lane"\) before it is published\n', text)
    return bool(m) and m.group(1) == i
'''

# Items this step held for authorship whose item changed since (the lane rewrote the README and named itself): check again.
HELD_AUTHORSHIP = AUTHORSHIP_HOLD + r'''
import glob, json, os
Q = "%s"
out = []
for p in sorted(glob.glob(Q + "/held/*.md")):
    i = os.path.basename(p)[:-3]
    item = Q + "/items/" + i + ".json"
    try:
        text = open(p).read()
    except OSError:
        continue
    if authorship_hold(i, text) and os.path.exists(item) and os.path.getmtime(item) > os.path.getmtime(p):
        out.append([i, text])
print(json.dumps(out))
''' % Q

REWRITE = r'''
import hashlib, json, os, sys
args = json.load(sys.stdin)
item_path, url, sha, files, placeholders, runs_dir = (args[k] for k in ("item", "url", "sha", "files", "placeholders", "runs_dir"))
base_url = url[:-len("/README.md")] if url.endswith("/README.md") else url.rsplit("/", 1)[0]
changed = []
for f in files:
    if not f.startswith(runs_dir + "/") or "/../" in f or not os.path.isfile(f) or not f.endswith((".md", ".txt")):
        continue
    t = open(f, encoding="utf-8").read()
    n = t
    for ph in placeholders:
        n = n.replace(ph, url)
    n = n.replace("<PROOF_BASE>", base_url).replace("PROOF_BASE", base_url)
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


# The 16 Dec bulk copy left 379 of 400 lab proof folders without their logs and screenshots, and 9 published pages
# went out that way: a README must not be published while files it names are missing from its folder. A shell brace
# list (`logs/integ-move-{a,b,c}.log`, nested ones too) names each of its expansions, and each must be there; a name with
# more than 64 expansions counts as missing. A name counts only strictly inside the folder's real path, through symlinks
# too, so a README can't make the check count a file outside its folder.
EVIDENCE_CHECK = r'''
import glob, json, os, re, sys
folder = sys.argv[1]
root = os.path.realpath(folder)
text = open(os.path.join(folder, 'README.md'), errors='replace').read()
refs = set()
for m in re.finditer(r'\]\(([^)\s]+)\)', text):
    t = m.group(1).split('#', 1)[0]
    if t and not re.match(r'[a-z][a-z0-9+.-]*:', t) and not t.startswith(('/', '../')):
        refs.add(t)
for m in re.finditer(r'`((?:logs|traces|screenshots|raw|captures|video)/[^`\s]+)`', text):
    refs.add(m.group(1).rstrip('.,;:'))
def expansions(ref):
    todo, done = [ref], []
    while todo:
        r = todo.pop()
        for start in [n for n, c in enumerate(r) if c == '{']:
            depth, cuts = 0, []
            for end in range(start, len(r)):
                depth += (r[end] == '{') - (r[end] == '}')
                if depth == 1 and r[end] == ',':
                    cuts.append(end)
                elif depth == 0:
                    break
            if depth == 0 and cuts:
                todo += [r[:start] + r[a + 1:b] + r[end + 1:] for a, b in zip([start] + cuts, cuts + [end])]
                break
        else:
            done.append(r)
        if len(todo) + len(done) > 64:
            return None
    return done
def inside(path):
    return path.startswith(root + '/')
def found(ref):
    path = os.path.normpath(os.path.join(root, ref))
    if os.path.isabs(ref) or not inside(path):
        return False
    parts = path[len(root) + 1:].split('/')
    wild = next((n for n, part in enumerate(parts) if any(c in part for c in '*?[')), None)
    if wild is None:
        return os.path.exists(path) and inside(os.path.realpath(path))
    base = os.path.realpath(os.path.join(root, *parts[:wild]))
    return (base == root or inside(base)) and any(inside(os.path.realpath(p)) for p in glob.glob(path))
def present(ref):
    alts = expansions(ref)
    return alts is not None and all(found(a) for a in alts)
print(json.dumps(sorted(r for r in refs if not present(r))))
'''


def missing_evidence(folder):
    p = ssh('aws', f'python3 - {shell_quote(folder)}', EVIDENCE_CHECK)
    try:
        return json.loads(p.stdout)
    except ValueError:
        return [f'(the check failed: {(p.stderr or p.stdout).strip()[-200:]})']


def author_check(item, folder):
    lane = item.get('lane') or ''
    # Lanes sometimes write a sentence into proof_author_lane ("lane X (Claude Opus 5.5, 16 Dec): ..."): use only the lane name.
    named = re.match(r'\s*(?:lane\s+)?([A-Z][A-Za-z0-9._-]+)', str(item.get('proof_author_lane') or ''))
    author_lane = named.group(1) if named else lane
    rhost = subprocess.run(['bash', '/home/user/sec/ledger/lane_host.sh', author_lane], capture_output=True, text=True).stdout.strip() or 'aws2'
    gchk = ssh(rhost, f'python3 - {shell_quote(author_lane)} {shell_quote(folder + "/README.md")}', GEMINI_TEXT_CHECK).stdout.strip()
    return author_lane, rhost, gchk


# The hold moves to the archive only while it is still the record HELD_AUTHORSHIP listed, read on the host right before
# the move: a hold changed since (a hand-written hold added) or gone stays as it is, and only a done move is reported.
RELEASE = AUTHORSHIP_HOLD + r'''
import json, os, sys, time
a = json.load(sys.stdin)
held = a["q"] + "/held/" + a["i"] + ".md"
try:
    text = open(held).read()
except FileNotFoundError:
    sys.exit("the hold is gone")
if text != a["text"] or not authorship_hold(a["i"], text):
    sys.exit("the hold is no longer the authorship record that was listed")
os.makedirs(a["q"] + "/held-archive", exist_ok=True)
os.rename(held, a["q"] + "/held-archive/" + a["i"] + ".md.released-" + time.strftime("%Y%m%dT%H%M%SZ", time.gmtime()) + "-authorship-ok")
print("RELEASED")
'''


def recheck(i, text):
    item = json.loads(ssh('aws', f'cat {Q}/items/{i}.json').stdout)
    m = FOLDER_RE.search(str(item.get('proof')))
    if not m:
        return
    author_lane, _rhost, gchk = author_check(item, m.group(1))
    if gchk == 'OK':
        rel = ssh('aws', f'python3 -c {shell_quote(RELEASE)}', inp=json.dumps({'q': Q, 'i': i, 'text': text}))
        if rel.returncode == 0 and rel.stdout.strip() == 'RELEASED':
            print(f'PROOF-UNHELD {i}: the README now passes the authorship check of lane {author_lane}', flush=True)
        else:
            print(f'PROOF-KEPT {i}: the README passes the authorship check of lane {author_lane}, but the hold stays (exit '
                  f'{rel.returncode}): ' + (rel.stderr or rel.stdout).strip()[-300:].replace('\n', ' | '), flush=True)


def prepare(i):
    """The publish of one item's proof folder, or None when it has nothing to publish or was held."""
    item = json.loads(ssh('aws', f'cat {Q}/items/{i}.json').stdout)
    if str(item.get('proof') or '').startswith('http'):
        return None
    m = FOLDER_RE.search(str(item.get('proof')))
    if not m:
        return hold(i, 'proof names no proof-for-publish folder')
    folder, name = m.group(1), m.group(2)
    readme = ssh('aws', f'head -n 5 {folder}/README.md').stdout
    if not readme:
        return hold(i, f'{folder}/README.md is missing')
    missing = missing_evidence(folder)
    if missing:
        more = f' and {len(missing) - 6} more' if len(missing) > 6 else ''
        return hold(i, f'{folder} lacks files its README names: {", ".join(missing[:6])}{more}; restore them (the lane work dir '
                       f'on aws2 or the published tracker copy) or fix the README before it is published')
    author_lane, rhost, gchk = author_check(item, folder)
    if gchk != 'OK':
        return hold(i, f'lane {author_lane} on {rhost}: {gchk or "authorship check failed"}; its proof README needs a Claude pass '
                       f'(a Claude lane rewrites it and sets "proof_author_lane") before it is published')
    title = next((ln.lstrip('# ').strip() for ln in readme.splitlines() if ln.startswith('#')), name)
    target = str(item.get('target') or name).split(' ')[0]
    row = f'| {target} | {title.replace("|", "/")} | see README | [README.md]({name}/README.md) |'
    return {'i': i, 'item': item, 'folder': folder, 'name': name, 'row': row, 'target': target}


def push(batch):
    """Publish the batch's folders in one tracker push: ({folder name: (README url, sha)}, output), urls None on failure."""
    folders = {}
    for b in batch:
        folders.setdefault(b['name'], b)
    args = [a for b in folders.values() for a in ('--src', b['folder'], '--name', b['name'], '--row', b['row'])]
    first = batch[0]
    msg = f'proofs: add {first["name"]} (proof for {first["target"]})' if len(folders) == 1 else f'proofs: add {len(folders)} proof folders'
    p = subprocess.run(['python3', PUBLISH, *args, '--msg', msg], capture_output=True, text=True, timeout=1800)
    out = p.stdout + p.stderr
    urls = {}
    for line in out.splitlines():
        m = re.fullmatch(r'README=(https://\S+/blob/([0-9a-f]{40})/proofs/([A-Za-z0-9._-]+)/README\.md)', line.strip())
        if m:
            urls[m.group(3)] = (m.group(1), m.group(2))
    if p.returncode != 0 or any(name not in urls for name in folders):
        return None, out
    return urls, out


def point_at(b, url, sha):
    item = b['item']
    files = [f for f in (item.get('planned') or []) if isinstance(f, str)] + [item.get(k) for k in ('body_file', 'reply_file', 'title_file') if item.get(k)]
    args = {'item': f'{Q}/items/{b["i"]}.json', 'url': url, 'sha': sha, 'files': files,
            'placeholders': list(PLACEHOLDERS), 'runs_dir': R}
    rw = ssh('aws', f'python3 -c {shell_quote(REWRITE)}', inp=json.dumps(args))
    if rw.returncode != 0:
        return hold(b['i'], 'published, but updating the item failed: ' + rw.stderr.strip()[-300:])
    print(f'PROOF-PUBLISHED {b["i"]} {url} replaced={rw.stdout.strip()[:200]}', flush=True)


def publish(batch):
    """One push for the whole batch; if the gate refuses it, one push per item, so only the refused item is held."""
    urls, out = push(batch)
    if urls is None and len(batch) > 1:
        print(f'PROOF-BATCH-FAIL {len(batch)} items: publishing one by one: ' + out.strip()[-300:].replace('\n', ' | '), flush=True)
        for b in batch:
            publish([b])
        return
    if urls is None:
        return hold(batch[0]['i'], 'publish_and_push.py failed: ' + out.strip()[-300:].replace('\n', ' | '))
    for b in batch:
        try:
            point_at(b, *urls[b['name']])
        except Exception as err:
            print(f'PROOF-FAIL {b["i"]}: {type(err).__name__}: {err}', flush=True)


def shell_quote(s):
    return "'" + s.replace("'", "'\"'\"'") + "'"


def main():
    with open(PROOF_LOCK, 'w') as lf:
        fcntl.flock(lf, fcntl.LOCK_EX)
        for i in ssh('aws', 'python3 -', NORMALIZE).stdout.split():
            print(f'PROOF-LOCAL {i}: its proof was a permalink with a placeholder; pointed back at its local folder', flush=True)
        for i, text in json.loads(ssh('aws', 'python3 -', HELD_AUTHORSHIP).stdout or '[]'):
            try:
                recheck(i, text)
            except Exception as err:
                print(f'PROOF-FAIL {i}: recheck: {type(err).__name__}: {err}', flush=True)
        batch, sources = [], {}
        for i in json.loads(ssh('aws', 'python3 -', LIST).stdout or '[]'):
            try:
                b = prepare(i)
            except Exception as err:
                print(f'PROOF-FAIL {i}: {type(err).__name__}: {err}', flush=True)
                continue
            if not b:
                continue
            # Two lanes may use one folder name for different folders: each version gets its own commit, so its permalink stays.
            if sources.setdefault(b['name'], b['folder']) != b['folder']:
                print(f'PROOF-DEFERRED {i}: proofs/{b["name"]} is published from another folder in this pass', flush=True)
                continue
            batch.append(b)
        if batch:
            publish(batch)


if __name__ == '__main__':
    sys.exit(main())
