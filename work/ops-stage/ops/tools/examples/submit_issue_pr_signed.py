#!/usr/bin/env python3
"""Submit: qubes-manager full-access issue (i-8), split-ssh issue + PR, pdf-converter qpdf issue.

Usage: python3 submit_k4.py i8|split-issue|split-pr|pdf
State in state.json next to this script.
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
STATE = os.path.join(HERE, 'state.json')
QI_REPO_ID = 'R_kgDOAeTFYg'
BUG_TYPE = 'IT_kwDOAJvXVc4AEsbi'
SHA_I8 = 'f118f900ca44ea6ae35e97edc32b8d2adf2e3c13'
SHA_SPLIT = '9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d'
SHA_PDF = '7ce19f5e3fc6a3f2cf645dd2bbcb15f14f3af022'
UP_SPLIT = 'QubesOS/qubes-app-linux-split-ssh'
FORK_SPLIT = 'faycalbaklouti/qubes-app-linux-split-ssh'
BRANCH = 'selinux-option-files'
BASE_SPLIT = 'b7082e9'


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


def load():
    return json.load(open(STATE)) if os.path.exists(STATE) else {}


def save(s):
    json.dump(s, open(STATE, 'w'), indent=1)


def check(body):
    left = re.findall(r'<PROOF_URL>|<PR_URL>|<ISSUE>|<SHA>|<URL>|\bperf2bm\b|e2e-k[0-9]', body)
    if left or len(body) > 65000 or not body.rstrip().endswith('Written with AI assistance.'):
        raise SystemExit(f'body check failed: {left}, {len(body)} chars')


def git(*args, cwd=None, env=None):
    return subprocess.run(['git', *args], cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout.strip()


def i8():
    s = load()
    if 'i8' in s:
        print('already', s['i8']); return
    t = open(os.path.join(HERE, 'i8-issue.md')).read()
    m = re.match(r'Title: (.*)\n\n', t)
    title, body = m.group(1).strip(), t[m.end():].strip() + '\n'
    old_lead = ("Whole screen right after OK (11:09:06 UTC; the window has closed, and the rule listed below was saved at "
                "that moment), then the reopened window (11:09:16):")
    assert body.count(old_lead) == 1, 'lead'
    body = body.replace(old_lead, "Whole screen with the window still open 75 s after Apply, when the first rule had already "
                                  "expired (11:09:01 UTC), then the reopened window after OK (11:09:16):")
    body = body.replace('![Screen right after OK](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<SHA>/'
                        'proofs/QubesOS__qubes-manager__fw-apply-ok/screen/s4-right-after-ok.png)',
                        '![Qube Settings still open 75 s after Apply, before OK](https://github.com/faycalbaklouti/'
                        'qubes-os-security-lab/raw/<SHA>/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/'
                        's3-window-open-75s-after-apply.png)')
    body = body.replace('<SHA>', SHA_I8)
    body = body.replace('<PROOF_URL>', f'{TRK}/blob/{SHA_I8}/proofs/QubesOS__qubes-manager__fw-apply-ok/README.md')
    rel = ("there I only checked it with a unit test.\n")
    if '#11319' not in body and body.count(rel) == 1:
        body = body.replace(rel, rel + "\nRelated but different: #11319 (`expire=` rules that stay active in the net qube "
                                       "after a `qubesd` restart). Here the first rule expired normally; the window saved a "
                                       "new one.\n")
    check(body)
    iss = create_issue(title, body)
    s['i8'] = iss
    save(s)
    print('created', iss)


def split_issue():
    s = load()
    if 'split_issue' in s:
        print('already', s['split_issue']); return
    title = open(os.path.join(HERE, 'split-ssh_issue-title.txt')).read().strip()
    body = open(os.path.join(HERE, 'split-ssh_issue.md')).read().strip() + '\n'
    body = body.replace('A one-line fix is in <PR_URL>. ', '')
    body = body.replace('<PROOF_URL>', f'{TRK}/blob/{SHA_SPLIT}/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md')
    check(body)
    iss = create_issue(title, body)
    s['split_issue'] = iss
    save(s)
    print('created', iss)


def split_pr():
    s = load()
    num = s['split_issue']['number']
    if 'split_pr' not in s:
        try:
            api('GET', f'/repos/{FORK_SPLIT}')
        except urllib.error.HTTPError:
            api('POST', f'/repos/{UP_SPLIT}/forks', {'default_branch_only': True})
            for _ in range(30):
                try:
                    if api('GET', f'/repos/{FORK_SPLIT}').get('parent', {}).get('full_name') == UP_SPLIT:
                        break
                except urllib.error.HTTPError:
                    pass
                time.sleep(5)
        repo = os.path.join(HERE, 'splitssh')
        if not os.path.isdir(repo):
            git('clone', '-q', f'https://github.com/{UP_SPLIT}.git', repo)
        git('fetch', '-q', 'origin', cwd=repo)
        live = git('rev-parse', 'origin/main', cwd=repo)
        if not live.startswith(BASE_SPLIT):
            raise SystemExit(f'upstream main moved to {live}; re-check first')
        git('checkout', '-q', '-B', BRANCH, 'origin/main', cwd=repo)
        patch = open(os.path.join(HERE, 'split-ssh.patch')).read().replace('<ISSUE>', str(num))
        p = os.path.join(HERE, 'split-ssh.fixed.patch')
        open(p, 'w').write(patch)
        git('am', '-q', '--gpg-sign', p, cwd=repo)
        print(git('log', '--show-signature', '-1', '--format=%H %an <%ae>%n%B', cwd=repo))
        askpass = os.path.join(HERE, 'askpass.sh')
        open(askpass, 'w').write('#!/bin/sh\ncase "$1" in *Username*) echo x-access-token ;; *) cat /home/user/ghub ;; esac\n')
        os.chmod(askpass, 0o700)
        env = dict(os.environ, GIT_ASKPASS=askpass, GIT_TERMINAL_PROMPT='0')
        git('push', '-q', '-f', f'https://github.com/{FORK_SPLIT}.git', f'{BRANCH}:{BRANCH}', cwd=repo, env=env)
        os.remove(askpass)
        title = open(os.path.join(HERE, 'split-ssh_pr-title.txt')).read().strip()
        body = open(os.path.join(HERE, 'split-ssh_pr.md')).read().strip() + '\n'
        body = body.replace('<ISSUE>', str(num))
        body = body.replace('<PROOF_URL>', f'{TRK}/blob/{SHA_SPLIT}/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md')
        check(body)
        pr = api('POST', f'/repos/{UP_SPLIT}/pulls', {'title': title, 'head': f'faycalbaklouti:{BRANCH}', 'base': 'main',
                                                      'body': body, 'maintainer_can_modify': True})
        s['split_pr'] = {'number': pr['number'], 'url': pr['html_url'], 'head': pr['head']['sha']}
        save(s)
        print('PR', s['split_pr'])
    iss = api('GET', f'/repos/QubesOS/qubes-issues/issues/{num}')
    url = s['split_pr']['url']
    if url not in iss['body']:
        anchor = 'Full logs, including the runs with the fix:'
        assert iss['body'].count(anchor) == 1, 'anchor'
        body = iss['body'].replace(anchor, f'A one-line fix is in {url}. {anchor}')
        api('PATCH', f'/repos/QubesOS/qubes-issues/issues/{num}', {'body': body})
        print('issue linked to PR')


def pdf():
    s = load()
    if 'pdf' in s:
        print('already', s['pdf']); return
    title = open(os.path.join(HERE, 'pdf_title.txt')).read().strip()
    body = open(os.path.join(HERE, 'pdf_issue.md')).read().strip() + '\n'
    body = body.replace('<PROOF_URL>', f'{TRK}/blob/{SHA_PDF}/proofs/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/README.md')
    check(body)
    iss = create_issue(title, body)
    s['pdf'] = iss
    save(s)
    print('created', iss)


if __name__ == '__main__':
    {'i8': i8, 'split-issue': split_issue, 'split-pr': split_pr, 'pdf': pdf}[sys.argv[1]]()
