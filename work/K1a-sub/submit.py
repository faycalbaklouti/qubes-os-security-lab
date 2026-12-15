#!/usr/bin/env python3
"""Submit the K1a kits.  Usage: python3 submit.py i-1|i-4|ss|kp   (state in state.json)"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
STATE = os.path.join(HERE, 'state.json')
ME = 'faycalbaklouti'
KEY = 'C639016166787AC6'
PRS = {
    'i-1': ('QubesOS/qubes-app-yubikey', 'main', 'da8f9e368261', 'yk-auth-refuse-unusable-key', 'i-1'),
    'ss': ('nil0x42/qubes-screenshooter', 'master', '8ac06ad8e06a', 'refuse-unstripped-screenshot',
           'nil0x42__qubes-screenshooter'),
    'kp': ('codewhitesec/qubes-keepass', 'main', 'cd22a3850988', 'xfce-focused-window', 'codewhitesec__qubes-keepass'),
}


def api(method, url, body=None):
    if not url.startswith('http'):
        url = 'https://api.github.com' + url
    req = urllib.request.Request(url, method=method, headers=H,
                                 data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(req, timeout=60) as r:
        raw = r.read()
    return json.loads(raw) if raw else None


def git(*args, cwd=None, env=None):
    return subprocess.run(['git', *args], cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout.strip()


def load():
    return json.load(open(STATE)) if os.path.exists(STATE) else {}


def save(s):
    json.dump(s, open(STATE, 'w'), indent=1)


def final(kit):
    t = open(os.path.join(HERE, 'final', f'{kit}.md'), encoding='utf-8').read()
    m = re.match(r'Title: (.*)\n\n', t)
    title, body = m.group(1).strip(), t[m.end():].strip() + '\n'
    assert re.search(r'\[(bug|sec|perf|feat):(low|mid|high)\]$', title), title
    left = re.findall(r'<PROOF_URL>|<IMG_URL[^>]*>|<VIDEO[^>]*>|<PATCH_URL>|<ISSUE>|\bperf2bm\b|<local-dispvm>', body)
    if left or len(body) > 65000 or not body.rstrip().endswith('Written with AI assistance.') \
            or body.count('<details>') != body.count('</details>'):
        raise SystemExit(f'body check failed: {left} {len(body)}')
    return title, body


def issue():
    s = load()
    if 'i-4' in s:
        print('already', s['i-4']); return
    title, body = final('i-4')
    live = api('GET', '/repos/QubesOS/qubes-app-linux-split-gpg/branches/main')['commit']['sha']
    if not live.startswith('7cf73390709f'):
        raise SystemExit(f'split-gpg main moved to {live}')
    q = '''mutation($repo: ID!, $title: String!, $body: String!, $type: ID!) {
      createIssue(input: {repositoryId: $repo, title: $title, body: $body,
                          issueTemplate: "Minor bug report (Markdown template)", issueTypeId: $type}) {
        issue { number url labels(first: 5) { nodes { name } } issueType { name } }
      }
    }'''
    d = api('POST', '/graphql', {'query': q, 'variables': {'repo': 'R_kgDOAeTFYg', 'title': title, 'body': body,
                                                            'type': 'IT_kwDOAJvXVc4AEsbi'}})
    if d.get('errors'):
        raise SystemExit(d['errors'])
    s['i-4'] = d['data']['createIssue']['issue']
    save(s)
    print('created', s['i-4'])


def pr(kit):
    up, base, base_sha, branch, kdir = PRS[kit]
    s = load()
    if kit in s:
        print('already', s[kit]); return
    title, body = final(kit)
    name = up.split('/')[1]
    fork = f'{ME}/{name}'
    try:
        api('GET', f'/repos/{fork}')
    except urllib.error.HTTPError:
        api('POST', f'/repos/{up}/forks', {'default_branch_only': True})
        for _ in range(40):
            try:
                if api('GET', f'/repos/{fork}').get('parent', {}).get('full_name') == up:
                    break
            except urllib.error.HTTPError:
                pass
            time.sleep(5)
    repo = os.path.join(HERE, 'repos', name)
    shutil.rmtree(repo, ignore_errors=True)
    try:
        git('clone', '-q', '--depth', '1', '--single-branch', '--branch', base, f'https://github.com/{up}.git', repo)
        live = git('rev-parse', f'origin/{base}', cwd=repo)
        if not live.startswith(base_sha):
            raise SystemExit(f'upstream {base} moved to {live}')
        git('checkout', '-q', '-B', branch, f'origin/{base}', cwd=repo)
        patch = [f for f in os.listdir(os.path.join(HERE, kdir)) if f.endswith('.patch')]
        assert len(patch) == 1
        git('am', '-q', f'--gpg-sign={KEY}', os.path.join(HERE, kdir, patch[0]), cwd=repo)
        print(git('log', '--show-signature', '-1', '--stat', '--format=%H %an <%ae>%n%B', cwd=repo))
        askpass = os.path.join(HERE, 'askpass.sh')
        open(askpass, 'w').write('#!/bin/sh\ncase "$1" in *Username*) echo x-access-token ;; *) cat /home/user/ghub ;; esac\n')
        os.chmod(askpass, 0o700)
        env = dict(os.environ, GIT_ASKPASS=askpass, GIT_TERMINAL_PROMPT='0')
        try:
            git('push', '-q', '-f', f'https://github.com/{fork}.git', f'{branch}:{branch}', cwd=repo, env=env)
        finally:
            os.remove(askpass)
        head = git('rev-parse', 'HEAD', cwd=repo)
    finally:
        shutil.rmtree(os.path.join(HERE, 'repos'), ignore_errors=True)
    p = api('POST', f'/repos/{up}/pulls', {'title': title, 'head': f'{ME}:{branch}', 'base': base, 'body': body,
                                          'maintainer_can_modify': True})
    s[kit] = {'number': p['number'], 'url': p['html_url'], 'head': p['head']['sha'], 'local_head': head,
              'title': title}
    save(s)
    print('PR', json.dumps(s[kit]))


if __name__ == '__main__':
    k = sys.argv[1]
    issue() if k == 'i-4' else pr(k)
