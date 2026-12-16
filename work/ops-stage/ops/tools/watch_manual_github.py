#!/usr/bin/env python3
"""Report GitHub actions on our account that the pipeline didn't make (the user's own posts, 15 Dec: "ensure you check the
comments I'm making manually on github with userscript"), once each, and log them in ACTIONS.md so duplicate checks see them."""
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

TOKEN = open('/home/user/ghub').read().split()[0]
STATE = '/home/user/sec/ledger/manual_github_state.json'
ACTIONS = '/tmp/opencode/completion-20261212/ACTIONS.md'
LOG_ACTION = '/tmp/opencode/completion-20261212/log_action.sh'
SINCE = sys.argv[1] if len(sys.argv) > 1 else '2026-12-15T23:00:00Z'
SKIP_REPO_PREFIXES = ('faycalbaklouti/github-work-',)  # the user's test repositories for their own GitHub client
# Every pipeline text carries an AI disclosure; the user's own comments never do (user, 15 Dec).
PIPELINE_DISCLOSURE = re.compile(r'(?i)\bAI[- ]assist')


def events():
    req = urllib.request.Request('https://api.github.com/users/faycalbaklouti/events?per_page=100',
                                 headers={'Authorization': f'Bearer {TOKEN}', 'Accept': 'application/vnd.github+json',
                                          'User-Agent': 'faycalbaklouti'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


def describe(ev):
    p, typ = ev['payload'], ev['type']
    if typ in ('IssueCommentEvent', 'PullRequestReviewCommentEvent', 'CommitCommentEvent') and p.get('action', 'created') == 'created':
        c = p['comment']
        return str(c['id']), c['html_url'], 'comment', c.get('body') or ''
    if typ == 'PullRequestReviewEvent':
        r = p['review']
        if not (r.get('body') or '').strip():
            return None  # an empty review only wraps inline comments, which arrive as their own events
        return str(r['id']), r['html_url'], 'review ' + (r.get('state') or ''), r.get('body') or ''
    if typ in ('IssuesEvent', 'PullRequestEvent') and p.get('action') in ('opened', 'closed', 'reopened'):
        obj = p.get('issue') or p.get('pull_request')
        # The Events API trims PullRequestEvent to base, head, id, number and url: no html_url, no title.
        url = obj.get('html_url') or f"https://github.com/{ev['repo']['name']}/pull/{obj['number']}"
        return f"{typ}-{obj['id']}-{p['action']}", url, p['action'], obj.get('title') or ''
    return None


while True:
    seen = json.load(open(STATE)) if os.path.exists(STATE) else {}
    try:
        evs = events()
    except Exception as err:
        print(f'MANUAL-WATCH-ERROR {err}', flush=True)
        time.sleep(300)
        continue
    log = open(ACTIONS).read()
    known = set(re.findall(r'(?:issuecomment-|discussion_r|pullrequestreview-)(\d+)', log))
    for ev in sorted(evs, key=lambda e: e['created_at']):
        d = describe(ev)
        if not d or ev['created_at'] < SINCE or ev['repo']['name'].startswith(SKIP_REPO_PREFIXES):
            continue
        key, url, what, body = d
        if key in seen or key in known or url in log or PIPELINE_DISCLOSURE.search(body):
            continue
        seen[key] = {'url': url, 'at': ev['created_at'], 'what': what}
        print(f"MANUAL-GITHUB-ACTION {ev['created_at']} {what} {url} | {' '.join(body.split())[:300]}", flush=True)
        subprocess.run([LOG_ACTION, f'(posted manually by the user, own GitHub client) {what} {url}'], check=False)
    json.dump(seen, open(STATE + '.tmp', 'w'), indent=1)
    os.replace(STATE + '.tmp', STATE)
    time.sleep(300)
