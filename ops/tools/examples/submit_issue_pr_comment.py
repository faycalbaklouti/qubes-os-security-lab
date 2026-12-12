#!/usr/bin/env python3
"""Submit the K2 kits (pdf-converter archive issue + PR, "Pages:" issue, split-ssh comment).

Usage: python3 submit_k2.py phase1|phase2|phase3
  phase1: fork the pdf-converter repo, create the archive issue, prepare the signed branch locally
  phase2: push the branch, open the PR, add the PR link to the issue
  phase3: create the "Pages:" issue and post the split-ssh comment on qubes-issues#1962
State is kept in state.json next to this script.
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
TRK_SHA = '82c02b404b83ce7ebf25157649e6a75fb47344dc'
PROOF = {
    'archive': f'{TRK}/blob/{TRK_SHA}/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md',
    'pages': f'{TRK}/blob/{TRK_SHA}/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/README.md',
    'ssh': f'{TRK}/tree/{TRK_SHA}/proofs/QubesOS__qubes-app-linux-split-ssh__agent-filter',
}
UPSTREAM = 'QubesOS/qubes-app-linux-pdf-converter'
FORK = 'faycalbaklouti/qubes-app-linux-pdf-converter'
BASE_SHA = '7ea66b6b66'
BRANCH = 'archive-other-filesystem'
STATE = os.path.join(HERE, 'state.json')
QI_REPO_ID = 'R_kgDOAeTFYg'
BUG_TYPE = 'IT_kwDOAJvXVc4AEsbi'
MAX_BYTES = 2200


def api(method, url, body=None):
    if not url.startswith('http'):
        url = 'https://api.github.com' + url
    req = urllib.request.Request(url, method=method, headers=H,
                                 data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(req, timeout=60) as r:
        raw = r.read()
    return json.loads(raw) if raw else None


def gql(query, variables):
    d = api('POST', '/graphql', {'query': query, 'variables': variables})
    if d.get('errors'):
        raise SystemExit(f'GraphQL errors: {d["errors"]}')
    return d['data']


def load_state():
    return json.load(open(STATE)) if os.path.exists(STATE) else {}


def save_state(s):
    json.dump(s, open(STATE, 'w'), indent=1)


def read_text(name):
    t = open(os.path.join(HERE, name), encoding='utf-8').read()
    m = re.match(r'Title: (.*)\n\n', t)
    if not m:
        raise SystemExit(f'{name}: no Title line')
    return m.group(1).strip(), t[m.end():].strip() + '\n'


def check_body(body):
    n = len(body.encode('utf-8'))
    left = re.findall(r'<PROOF_URL>|<URL>|#PR\b|#ISSUE\b|\bperf2bm\b|e2e-k2', body)
    if n > MAX_BYTES or left:
        raise SystemExit(f'body check failed: {n} bytes, leftovers {left}')
    return n


def create_issue(title, body):
    q = '''mutation($repo: ID!, $title: String!, $body: String!, $type: ID!, $tpl: String!) {
      createIssue(input: {repositoryId: $repo, title: $title, body: $body,
                          issueTemplate: $tpl, issueTypeId: $type}) {
        issue { number url labels(first: 5) { nodes { name } } issueType { name } }
      }
    }'''
    return gql(q, {'repo': QI_REPO_ID, 'title': title, 'body': body, 'type': BUG_TYPE,
                 'tpl': ('Minor bug report (Markdown template)' if os.environ.get('QI_TEMPLATE') == 'minor'
                         else 'Bug report (Markdown template)')})['createIssue']['issue']


def git(*args, cwd=None, env=None):
    return subprocess.run(['git', *args], cwd=cwd, env=env, check=True,
                          capture_output=True, text=True).stdout.strip()


def phase1():
    s = load_state()
    # 1. fork
    if 'fork' not in s:
        api('POST', f'/repos/{UPSTREAM}/forks', {'default_branch_only': True})
        for _ in range(30):
            try:
                f = api('GET', f'/repos/{FORK}')
                if f.get('parent', {}).get('full_name') == UPSTREAM:
                    break
            except urllib.error.HTTPError:
                pass
            time.sleep(5)
        s['fork'] = FORK
        save_state(s)
        print('fork ready', FORK)
    # 2. archive issue (without the PR link; phase2 adds it)
    if 'issue_archive' not in s:
        title, body = read_text('pdf-converter-archive-exdev_issue.md')
        body = body.replace(' Fix with test results: QubesOS/qubes-app-linux-pdf-converter#PR.', '')
        body = body.replace('<PROOF_URL>', PROOF['archive'])
        n = check_body(body)
        live = api('GET', f'/repos/{UPSTREAM}/branches/main')['commit']['sha']
        if not live.startswith(BASE_SHA):
            raise SystemExit(f'upstream main moved to {live}; re-check before posting')
        iss = create_issue(title, body)
        s['issue_archive'] = iss
        save_state(s)
        print('issue created', iss, f'{n} bytes')
    num = s['issue_archive']['number']
    # 3. local signed branch
    repo = os.path.join(HERE, 'pdfconv')
    if not os.path.isdir(repo):
        git('clone', '-q', f'https://github.com/{UPSTREAM}.git', repo)
    git('fetch', '-q', 'origin', cwd=repo)
    git('checkout', '-q', '-B', BRANCH, BASE_SHA, cwd=repo)
    patch = open(os.path.join(HERE, 'pdf-converter-archive-exdev_patch_0001-client-archive-originals-stored-on-another-filesyste.patch')).read()
    patch = patch.replace('Fixes QubesOS/qubes-issues#ISSUE', f'Fixes QubesOS/qubes-issues#{num}')
    p = os.path.join(HERE, 'fixed.patch')
    open(p, 'w').write(patch)
    git('am', '-q', '--gpg-sign', p, cwd=repo)
    print(git('log', '--show-signature', '-1', '--format=%H%n%an <%ae>%n%B', cwd=repo))
    print(git('diff', '--stat', BASE_SHA, 'HEAD', cwd=repo))
    s['branch_head'] = git('rev-parse', 'HEAD', cwd=repo)
    save_state(s)


def phase2():
    s = load_state()
    repo = os.path.join(HERE, 'pdfconv')
    num = s['issue_archive']['number']
    askpass = os.path.join(HERE, 'askpass.sh')
    with open(askpass, 'w') as fh:
        fh.write('#!/bin/sh\ncase "$1" in *Username*) echo x-access-token ;; *) cat /home/user/ghub ;; esac\n')
    os.chmod(askpass, 0o700)
    env = dict(os.environ, GIT_ASKPASS=askpass, GIT_TERMINAL_PROMPT='0')
    if 'pr' not in s:
        git('push', '-q', f'https://github.com/{FORK}.git', f'{BRANCH}:{BRANCH}', cwd=repo, env=env)
        title, body = read_text('pdf-converter-archive-exdev_pr.md')
        body = body.replace('QubesOS/qubes-issues#ISSUE', f'QubesOS/qubes-issues#{num}')
        body = body.replace('<PROOF_URL>', PROOF['archive'])
        n = check_body(body)
        pr = api('POST', f'/repos/{UPSTREAM}/pulls', {'title': title, 'head': f'faycalbaklouti:{BRANCH}',
                                                      'base': 'main', 'body': body,
                                                      'maintainer_can_modify': True})
        s['pr'] = {'number': pr['number'], 'url': pr['html_url'], 'head': pr['head']['sha']}
        save_state(s)
        print('PR', s['pr'], f'{n} bytes')
    os.remove(askpass)
    # add the PR link to the issue
    iss = api('GET', f'/repos/QubesOS/qubes-issues/issues/{num}')
    link = f' Fix with test results: {UPSTREAM}#{s["pr"]["number"]}.'
    if f'#{s["pr"]["number"]}' not in iss['body']:
        anchor = 'Seen on Qubes OS 4.3.2 with the shipped 2.2.1 package and with an RPM built from main.'
        if anchor not in iss['body']:
            raise SystemExit('anchor sentence not found in the live issue body')
        body = iss['body'].replace(anchor, anchor + link)
        check_body(body)
        api('PATCH', f'/repos/QubesOS/qubes-issues/issues/{num}', {'body': body})
        print('issue body updated with the PR link')


def phase3():
    s = load_state()
    if 'issue_pages' not in s:
        title, body = read_text('pdf-converter-pages-metadata_issue.md')
        body = body.replace('<PROOF_URL>', PROOF['pages'])
        n = check_body(body)
        iss = create_issue(title, body)
        s['issue_pages'] = iss
        save_state(s)
        print('issue created', iss, f'{n} bytes')
    if 'comment_1962' not in s:
        t = open(os.path.join(HERE, 'split-ssh-agent-filter_comment.md'), encoding='utf-8').read()
        body = t.split('\n---\n', 1)[1].strip() + '\n'
        body = body.replace('<PROOF_URL>', PROOF['ssh'])
        n = check_body(body)
        last = api('GET', '/repos/QubesOS/qubes-issues/issues/1962/comments?per_page=100')[-1]
        if last['user']['login'] == 'faycalbaklouti':
            raise SystemExit('last comment on #1962 is already ours')
        c = api('POST', '/repos/QubesOS/qubes-issues/issues/1962/comments', {'body': body})
        s['comment_1962'] = {'id': c['id'], 'url': c['html_url']}
        save_state(s)
        print('comment posted', c['html_url'], f'{n} bytes')


if __name__ == '__main__':
    {'phase1': phase1, 'phase2': phase2, 'phase3': phase3}[sys.argv[1]]()
