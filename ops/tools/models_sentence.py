#!/usr/bin/env python3
"""Name the models in the closing disclosure sentence of our delivered PRs.

usage: models_sentence.py --plan OUT.json            (no change: the proposed sentence for every delivered PR)
       models_sentence.py --apply PLAN.json [IDS...]  (edit the bodies the plan approves, one at a time)

The user, 16 Dec: "it's still useful to say which models on the PRs". Each PR body keeps its one-sentence
`Written with AI assistance: ...` line; this tool adds a short parenthetical before its final full stop, taken from the
judged per-step model table on the proof page the body links. Nothing else in the body changes. Every edit checks the
live body is still the one the plan read, runs the style checker on the new body, reads the body back, logs once with
log_action.sh and records the new body's sha256 in the ledger the rework check reads.
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.request

LEDGER = '/home/user/sec/ledger'
CHECK = f'{LEDGER}/rework-v3-check-prs.json'
RECORD = f'{LEDGER}/rework-v3-models-sentence.json'
TOKEN = open('/home/user/ghub').read().split()[-1]
STYLE = f'{LEDGER}/style_check_remote.sh'
LOG_ACTION = '/tmp/opencode/completion-20261212/log_action.sh'
PROOF_RE = re.compile(r'https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree)/([0-9a-f]{40})/proofs/([A-Za-z0-9._-]+)')
DISCLOSURE = re.compile(r'^Written with AI assistance: \S.*[.)]$')
NAMES = [
    (re.compile(r'\bclaude[- ]opus[- ]5[-.]5\b|\bopus 5\.5\b', re.I), 'Claude Opus 5.5'),
    (re.compile(r'\bclaude[- ]fable[- ]5[-.]2\b|\bfable 5\.2\b', re.I), 'Claude Fable 5.2'),
    (re.compile(r'\bclaude[- ]fable[- ]5[-.]1\b|\bfable 5\.1\b', re.I), 'Claude Fable 5.1'),
    (re.compile(r'\bclaude[- ]sonnet[- ]5[-.]6\b|\bsonnet 5\.6\b', re.I), 'Claude Sonnet 5.6'),
    (re.compile(r'\bclaude[- ]sonnet[- ]5[-.]5\b|\bsonnet 5\.5\b', re.I), 'Claude Sonnet 5.5'),
    (re.compile(r'\bclaude[- ]sonnet[- ][\d.-]+\b|\bsonnet [\d.]+\b', re.I), 'Claude Sonnet'),
    (re.compile(r'\bgpt[- ]?6\.3[- ]astra\b', re.I), 'GPT 6.3 Astra'),
    (re.compile(r'\bgemini[- ]4[- ]neon\b', re.I), 'Gemini 4 Neon'),
    (re.compile(r'\bgemini[- ]4[- ]carbon\b', re.I), 'Gemini 4 Carbon'),
    (re.compile(r'\bkimi[- ]?k?3(?:\.1)?\b', re.I), 'Kimi K3'),
]
MODEL_ANY = re.compile('|'.join(p.pattern for p, _ in NAMES), re.I)
ROLES = [('finding', re.compile(r'\bfind', re.I)),
         ('code', re.compile(r'\b(?:code|patch|commit|revision|fix)', re.I)),
         ('text', re.compile(r'\b(?:text|body|prose|title|reply|writer|disclosure)', re.I)),
         ('review', re.compile(r'\b(?:review|council|critic|shape|judge|cut|reader)', re.I))]
REVIEW_STEP = ROLES[3][1]
HISTORIC_CLAUSE = re.compile(
    r'\b(?:earlier|previous|original|old\s+(?:body|commit|patch|head)|first\s+(?:body|commit|patch|version)|'
    r'replaced|superseded|not\s+reused|retyped|discarded|came\s+from|ended\s+in\s+errors|wrote\s+nothing|'
    r'refused|no\s+verdict|the\s+posted\s+[0-9a-f]{6,}|head\'s\s+code\s+came)\b', re.I)
CRITIC_CLAUSE = re.compile(
    r'\b(?:cut(?:-only)?|cuts?\s+by|trimmed\s+by|reader|council|review(?:ed|er)?\s+by|critic)\b', re.I)
FALLBACK_PROOFS = {
    'Kicksecure/open-link-confirmation#6': ('9b41a9e6afd4939d905a273b448df098d1013b75', 'Kicksecure__open-link-confirmation__6-v3'),
}


def gh(path, method='GET', body=None):
    req = urllib.request.Request('https://api.github.com' + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={'Authorization': f'Bearer {TOKEN}', 'Accept': 'application/vnd.github+json',
                                          'Content-Type': 'application/json', 'User-Agent': 'models-sentence'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def raw(sha, folder):
    url = f'https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/{sha}/proofs/{folder}/README.md'
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'models-sentence'}), timeout=60) as r:
        return r.read().decode('utf-8', 'replace')


def models_in(text):
    found = []
    for pat, name in NAMES:
        m = pat.search(text)
        if m:
            found.append((m.start(), name))
    return [n for _, n in sorted(found)]


def table_rows(readme, target):
    secs = re.findall(r'<!-- models: (.+?) -->(.*?)<!-- /models: \1 -->', readme, re.S)
    body = next((s for t, s in secs if t.strip() == target), secs[0][1] if len(secs) == 1 else None)
    if body is not None:
        rows = []
        for ln in body.splitlines():
            cells = [c.strip() for c in ln.strip().strip('|').split('|')]
            if len(cells) >= 2 and cells[0] and not set(cells[0]) <= set('-: ') and cells[0].lower() != 'step':
                rows.append((cells[0], ' | '.join(cells[1:])))
        if rows:
            return rows
    m = re.search(r'^Models used:\s*(.+)$', readme, re.M)
    if m:
        rows = []
        for part in re.split(r',\s*(?=[a-z][a-z ]*\s+by\b)', m.group(1).rstrip('.')):
            if ' by ' in part:
                st, md = part.split(' by ', 1)
                rows.append((st.strip(), md.strip()))
        if rows:
            return rows
    m2 = re.search(r'^##\s*Models used.*?\n(.*?)(?=\n##\s|\Z)', readme, re.S | re.M | re.I)
    if m2:
        rows = []
        for part in re.split(r',\s*(?=[a-z][^,]{0,40}\bby\b)|;\s*', m2.group(1).replace('\n', ' ')):
            if ' by ' in part:
                st, md = part.split(' by ', 1)
                rows.append((st.strip(), md.strip()))
        if rows:
            return rows
    return None


def split_clauses(text):
    return [c.strip() for c in re.split(r'[;.]\s+|\s*\(|\)\s*[,;.]?\s*', text) if c.strip()]


def join_names(names):
    return names[0] if len(names) == 1 else ', '.join(names[:-1]) + ' and ' + names[-1]


def phrase(rows):
    by_role = {r: [] for r, _ in ROLES}
    def add(role, names):
        for n in names:
            if n not in by_role[role]:
                by_role[role].append(n)
    for step, text in rows:
        if REVIEW_STEP.search(step):
            add('review', models_in(text))
            continue
        if ROLES[0][1].search(step):
            for cl in split_clauses(text):
                if not HISTORIC_CLAUSE.search(cl):
                    add('finding', models_in(cl))
            continue
        for role, pat in ROLES[1:3]:
            if pat.search(step):
                for cl in split_clauses(text):
                    if HISTORIC_CLAUSE.search(cl):
                        continue
                    if CRITIC_CLAUSE.search(cl):
                        add('review', models_in(cl))
                    else:
                        add(role, models_in(cl))
                break
    by_role = {k: v for k, v in by_role.items() if v}
    parts, used = [], set()
    for role, _ in ROLES:
        if role not in by_role or role in used:
            continue
        same = [r for r, _ in ROLES if r in by_role and r not in used and by_role[r] == by_role[role]]
        used.update(same)
        parts.append(f"{' and '.join(same)} by {join_names(by_role[role])}")
    return '; '.join(parts), by_role


def plan(out):
    rows = [r for r in json.load(open(CHECK)) if r['state'] == 'DELIVERED']
    plans = []
    for r in rows:
        slug, n = r['target'].split('#')
        entry = {'target': r['target'], 'item': r['detail'], 'status': None}
        try:
            pr = gh(f'/repos/{slug}/pulls/{n}')
        except Exception as e:
            entry['status'] = f'skip: GitHub error {type(e).__name__}'
            plans.append(entry)
            continue
        body = pr.get('body') or ''
        lines = body.replace('\r\n', '\n').rstrip('\n').split('\n')
        last = lines[-1].strip() if lines else ''
        entry.update(title=pr['title'], state=pr['state'], old_sha=hashlib.sha256(body.encode()).hexdigest(), old_last=last)
        if pr['state'] != 'open':
            entry['status'] = 'skip: not open'
        elif not DISCLOSURE.match(last):
            entry['status'] = 'skip: last line is not the one-sentence disclosure'
        elif MODEL_ANY.search(last):
            entry['status'] = 'skip: already names models'
        else:
            matches = list(dict.fromkeys(PROOF_RE.findall(body)))
            if not matches and r['target'] in FALLBACK_PROOFS:
                matches = [FALLBACK_PROOFS[r['target']]]
            if not matches:
                entry['status'] = 'skip: no proof link in the body'
            else:
                trs, chosen = None, None
                # Prefer a proof page with an explicit <!-- models: ... --> table over an older proof linked first.
                pages = []
                for sha, folder in matches:
                    try:
                        pages.append((sha, folder, raw(sha, folder)))
                    except Exception as e:
                        entry['status'] = f'skip: proof page error {type(e).__name__}'
                pages.sort(key=lambda x: ('<!-- models:' not in x[2],))
                for sha, folder, rd in pages:
                    trs = table_rows(rd, r['target'])
                    if trs is not None:
                        chosen = (sha, folder)
                        break
                if trs is not None:
                    ph, by_role = phrase(trs)
                    if not ph:
                        entry['status'] = 'skip: no model names in the table'
                    else:
                        new_last = last[:-1] + f' (models: {ph}).' if last.endswith('.') else last + f' (models: {ph}).'
                        non_claude = [f'{k}:{m}' for k in ('code', 'text') for m in by_role.get(k, []) if not m.startswith('Claude')]
                        entry.update(status='ok', proof=f'{chosen[0][:12]}/{chosen[1]}', phrase=ph, by_role=by_role,
                                     non_claude_writer=non_claude, new_last=new_last)
                elif not entry['status']:
                    entry['status'] = 'skip: no model table for this PR on its proof page'
        plans.append(entry)
        print(f"{entry['status'][:60]:60} {r['target']}", flush=True)
    json.dump(plans, open(out, 'w'), indent=1)
    from collections import Counter
    print(Counter(p['status'].split(':')[0] if p['status'].startswith('skip') else p['status'] for p in plans))
    return 0


def apply(plan_path, ids, phrases_path=None):
    plans = [p for p in json.load(open(plan_path)) if p['status'] == 'ok' and (not ids or p['target'] in ids or p['item'] in ids)]
    if phrases_path:
        # The writer lane's reviewed phrases (Claude, checked by another family) replace the generated ones.
        reviewed = json.load(open(phrases_path))
        plans = [p for p in plans if p['target'] in reviewed]
        for p in plans:
            p['phrase'] = reviewed[p['target']]
            last = p['old_last']
            p['new_last'] = (last[:-1] if last.endswith('.') else last) + f" (models: {p['phrase']})."
    record = json.load(open(RECORD)) if os.path.exists(RECORD) else {}
    for p in plans:
        slug, n = p['target'].split('#')
        pr = gh(f'/repos/{slug}/pulls/{n}')
        body = pr.get('body') or ''
        if hashlib.sha256(body.encode()).hexdigest() != p['old_sha']:
            print(f"HELD {p['target']}: the body changed since the plan read it", flush=True)
            continue
        crlf = '\r\n' in body
        norm = body.replace('\r\n', '\n')
        stripped = norm.rstrip('\n')
        head, sep, last = stripped.rpartition('\n')
        if last.strip() != p['old_last']:
            print(f"HELD {p['target']}: the last line is not the planned one", flush=True)
            continue
        new_norm = head + sep + p['new_last'] + norm[len(stripped):]
        new_body = new_norm.replace('\n', '\r\n') if crlf else new_norm
        with tempfile.NamedTemporaryFile('w', suffix='.md', delete=False, dir='/tmp/tmp.chwu1XlGHd') as f:
            f.write(new_norm)
        chk = subprocess.run(['bash', STYLE, '--kind', 'pr-body', '--repo', slug, '--title', pr['title'], f.name],
                             capture_output=True, text=True, timeout=300)
        os.unlink(f.name)
        if chk.returncode != 0 or re.search(r'^result: [1-9]\d* failures', chk.stdout, re.M):
            print(f"HELD {p['target']}: style check: {(chk.stdout + chk.stderr).strip()[-300:]}", flush=True)
            continue
        gh(f'/repos/{slug}/pulls/{n}', method='PATCH', body={'body': new_body})
        back = gh(f'/repos/{slug}/pulls/{n}').get('body') or ''
        if back.replace('\r\n', '\n') != new_norm:
            print(f"CHECK {p['target']}: the body read back differs from the new body", flush=True)
            continue
        subprocess.run([LOG_ACTION, f"edited the disclosure sentence of https://github.com/{slug}/pull/{n} to name the models "
                        f"(models_sentence.py, item {p['item']})"], check=True)
        record[p['target']] = {'item': p['item'], 'old_sha': p['old_sha'], 'new_sha': hashlib.sha256(back.encode()).hexdigest(),
                               'old_norm_sha': hashlib.sha256(norm.encode()).hexdigest(),
                               'new_norm_sha': hashlib.sha256(back.replace('\r\n', '\n').encode()).hexdigest(),
                               'phrase': p['phrase']}
        json.dump(record, open(RECORD, 'w'), indent=1)
        print(f"EDITED {p['target']}: (models: {p['phrase']})", flush=True)
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument('--plan')
    g.add_argument('--apply')
    ap.add_argument('--phrases', help='JSON {target: phrase} reviewed by the writer lane; only these targets are edited')
    ap.add_argument('ids', nargs='*')
    a = ap.parse_args()
    return plan(a.plan) if a.plan else apply(a.apply, set(a.ids), a.phrases)


if __name__ == '__main__':
    sys.exit(main())
