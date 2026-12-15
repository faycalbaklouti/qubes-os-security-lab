#!/usr/bin/env python3
"""Append full test traces (collapsed <details> blocks) to a GitHub PR/issue body or comment.

Usage: python3 add_traces.py spec.json [--post]
spec.json:
{
  "target": {"repo": "owner/name", "number": 67}            # PR or issue body
         or {"repo": "owner/name", "comment_id": 123},       # issue comment
  "tracker_sha": "<full sha>",                               # tracker commit the paths refer to
  "intro": "Full traces of the runs above (verbatim; lab host names removed):",
  "insert_text": "Tested ... (optional paragraph added above the traces if insert_marker is absent)",
  "insert_marker": "Tested on",                                  # optional, defaults to the text's start
  "replace": {"old exact text": "new text"},                     # optional exact replacements in the body
  "append_at_end": false,                                         # true if the body has no disclosure line
  "blocks": [
    {"summary": "Before: main 7ea66b6 RPM", "path": "proofs/.../logs/live-main.log",
     "cut_at": "--- firewall console"}                        # optional: keep text before this marker only
  ]
}
Blocks are inserted before the final "Written with AI assistance." line. Without --post it prints the
new body size and a preview. With --post it re-reads the live body, checks it still matches what was
previewed, and PATCHes it. Idempotent: does nothing if the intro line is already present.
"""
import json
import subprocess
import sys
import urllib.request

TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
TRK_URL = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
LIMIT = 65000
DISCLOSURE = 'Written with AI assistance.'


def api(method, url, body=None):
    req = urllib.request.Request('https://api.github.com' + url, method=method, headers=H,
                                 data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read() or b'null')


def tracker_file(sha, path):
    out = subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws',
                          f'git -C /srv/qubes-lab/tracker show {sha}:{path}'],
                         check=True, capture_output=True, timeout=120)
    return out.stdout.decode('utf-8', 'replace')


def build_blocks(spec):
    sha = spec['tracker_sha']
    parts = ['', spec['intro'], '']
    for b in spec['blocks']:
        text = tracker_file(sha, b['path']).rstrip('\n')
        note = ''
        if b.get('cut_at') and b['cut_at'] in text:
            text = text.split(b['cut_at'], 1)[0].rstrip('\n')
            note = f'\n(Lines after `{b["cut_at"]}` are omitted here; they are in the full file.)\n'
        fence = '````' if '```' in text else '```'
        link = f'{TRK_URL}/blob/{sha}/{b["path"]}'
        parts.append(f'<details><summary>{b["summary"]}</summary>\n\n{fence}text\n{text}\n{fence}\n{note}\nFull file: {link}\n\n</details>\n')
    return '\n'.join(parts)


def get_body(t):
    if 'comment_id' in t:
        return api('GET', f'/repos/{t["repo"]}/issues/comments/{t["comment_id"]}')['body']
    return api('GET', f'/repos/{t["repo"]}/issues/{t["number"]}')['body']


def set_body(t, body):
    if 'comment_id' in t:
        return api('PATCH', f'/repos/{t["repo"]}/issues/comments/{t["comment_id"]}', {'body': body})
    return api('PATCH', f'/repos/{t["repo"]}/issues/{t["number"]}', {'body': body})


def main():
    spec = json.load(open(sys.argv[1]))
    post = '--post' in sys.argv
    t = spec['target']
    body = get_body(t).replace('\r\n', '\n')
    if spec['intro'] in body:
        print('already has traces; nothing to do')
        return
    stripped = body.rstrip()
    tail = DISCLOSURE
    if stripped.endswith(DISCLOSURE):
        head = stripped[: -len(DISCLOSURE)].rstrip('\n')
    elif spec.get('append_at_end'):
        head, tail = stripped, ''
    else:
        raise SystemExit('body does not end with the disclosure line; set "append_at_end": true to append')
    for a, b in spec.get('replace', {}).items():
        head = head.replace(a, b)
    ins = spec.get('insert_text')
    if ins and spec.get('insert_marker', ins[:60]) not in head:
        head = head.rstrip('\n') + '\n\n' + ins.strip() + '\n'
    new = head + '\n' + build_blocks(spec) + ('\n' + tail if tail else '') + '\n'
    n = len(new)
    print(f'target {t}: old {len(body)} chars, new {n} chars, {len(spec["blocks"])} blocks')
    if n > LIMIT:
        raise SystemExit(f'too long ({n} > {LIMIT}); use cut_at or fewer blocks')
    if not post:
        print(new[len(head): len(head) + 1500])
        return
    live = get_body(t).replace('\r\n', '\n')
    if live != body:
        raise SystemExit('live body changed since it was read; re-run')
    set_body(t, new)
    print('updated')


if __name__ == '__main__':
    main()
