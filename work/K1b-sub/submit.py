#!/usr/bin/env python3
"""Open one K1b community PR.

Usage: python3 submit.py <kit> <tracker_sha>
State in state.json next to this script.
"""
import glob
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
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
STATE = os.path.join(HERE, 'state.json')
ME = 'faycalbaklouti'

KITS = {
    'shared-folders': ('Rudd-O/qubes-shared-folders', 'master', '0a2fd60', 'connecttofolder-no-symlinks',
                       'Rudd-O__qubes-shared-folders__symlink-escape'),
    'shaker-git': ('unman/shaker', 'main', '963a992', 'git-check-repo-argument', 'unman__shaker__git-repo-argument'),
    'shaker-gh-key': ('unman/shaker', 'main', '963a992', 'gh-cli-signing-key', 'unman__shaker__gh-signing-key'),
    'v4l2loopback': ('v4l2loopback/v4l2loopback', 'main', '1023148', 'clamp-qbuf-bytesused',
                     'v4l2loopback__v4l2loopback__qbuf-bytesused'),
    'qubes-pass': ('Rudd-O/qubes-pass', 'master', '528bff5', 'passread-exit-status',
                   'Rudd-O__qubes-pass__passread-exit-status'),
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


def main():
    kit, sha = sys.argv[1], sys.argv[2]
    up, base, base_sha, branch, pname = KITS[kit]
    s = load()
    if kit in s:
        print('already', s[kit]); return
    t = open(os.path.join(HERE, kit, 'pr-final.md')).read()
    m = re.match(r'Title: (.*)\n\n', t)
    title, body = m.group(1).strip(), t[m.end():].strip() + '\n'
    pdir = f'{TRK}/blob/{sha}/proofs/{pname}/'
    body = body.replace('<PROOF_URL>/', pdir).replace('<PROOF_URL>', pdir + 'README.md')
    left = re.findall(r'<[A-Z][A-Z_]*>|\bperf2bm\b|<local-dispvm>', body)
    if left or len(body) > 65000 or not body.rstrip().endswith('Written with AI assistance.'):
        raise SystemExit(f'body check failed: {left}, {len(body)} chars')
    if body.count('<details>') != body.count('</details>'):
        raise SystemExit('unbalanced details')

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
    git('clone', '-q', '--depth', '1', '--single-branch', '--branch', base, f'https://github.com/{up}.git', repo)
    live = git('rev-parse', f'origin/{base}', cwd=repo)
    if not live.startswith(base_sha):
        raise SystemExit(f'upstream {base} moved to {live}; re-check first')
    git('am', '--abort', cwd=repo) if os.path.isdir(os.path.join(repo, '.git', 'rebase-apply')) else None
    git('checkout', '-q', '-B', branch, f'origin/{base}', cwd=repo)
    patch = glob.glob(os.path.join(HERE, kit, '*.patch'))
    assert len(patch) == 1
    git('am', '-q', '--gpg-sign', patch[0], cwd=repo)
    cm = os.path.join(HERE, kit, 'commit-msg-final.txt')
    if os.path.exists(cm):
        git('commit', '-q', '--amend', '-S', '-F', cm, cwd=repo)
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
    pr = api('POST', f'/repos/{up}/pulls', {'title': title, 'head': f'{ME}:{branch}', 'base': base,
                                           'body': body, 'maintainer_can_modify': True})
    s[kit] = {'number': pr['number'], 'url': pr['html_url'], 'head': pr['head']['sha'], 'local_head': head,
              'title': title, 'proof': pdir + 'README.md'}
    save(s)
    shutil.rmtree(repo, ignore_errors=True)
    print('PR', json.dumps(s[kit]))


if __name__ == '__main__':
    main()
