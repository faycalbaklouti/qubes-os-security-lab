#!/usr/bin/env python3
"""Regression check for the openQArun comment validation in api/gitlab_api.py.

Loads the real gitlab_api.py from the directory given as argv[1], replaces
requests.get/requests.post with local stubs (no network access), sends signed
GitHub comment webhooks to /api/github-event through Flask's test client and
prints, for each comment, the HTTP answer and the pipeline variables that
would have been sent to the GitLab trigger.

argv[2], when given, is used as USER_ALLOWLIST; otherwise it stays unset,
which is the default in config_defaults.
"""
import hashlib
import hmac
import importlib.util
import json
import os
import sys

moddir = sys.argv[1]
allowlist = sys.argv[2] if len(sys.argv) > 2 else None

os.environ['GITHUB_WEBHOOK_KEY'] = 'lab-key'
os.environ['GITLAB_TRIGGER_TOKEN'] = 'lab-token'
os.environ['GITLAB_TRIGGER_URL'] = 'https://gitlab.invalid/trigger'
if allowlist:
    os.environ['USER_ALLOWLIST'] = allowlist
else:
    os.environ.pop('USER_ALLOWLIST', None)

spec = importlib.util.spec_from_file_location(
    'gitlab_api', os.path.join(moddir, 'gitlab_api.py'))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

ISSUE_URL = 'https://api.github.invalid/repos/QubesOS/qubes-core-admin/issues/1'
PR_URL = 'https://api.github.invalid/repos/QubesOS/qubes-core-admin/pulls/1'
posted = []


class FakeResp:
    def __init__(self, data):
        self._data = data

    def raise_for_status(self):
        pass

    def json(self):
        return self._data


def fake_get(url, *args, **kwargs):
    if url == ISSUE_URL:
        return FakeResp({'pull_request': {'url': PR_URL}})
    if url == PR_URL:
        return FakeResp({'head': {'sha': 'a' * 40},
                         'base': {'repo': {'full_name': 'QubesOS/qubes-core-admin'}}})
    raise AssertionError('unexpected GET ' + url)


def fake_post(url, data=None, **kwargs):
    posted.append((url, dict(data)))
    return FakeResp({'web_url': 'https://gitlab.invalid/pipeline/1'})


mod.requests.get = fake_get
mod.requests.post = fake_post
client = mod.app.test_client()

print('module:', os.path.join(moddir, 'gitlab_api.py'))
print('config user_allowlist:', repr(mod.config['user_allowlist']))


def send(user, body):
    payload = json.dumps({
        'action': 'created',
        'repository': {'full_name': 'QubesOS/qubes-core-admin'},
        'comment': {'user': {'login': user}, 'body': body,
                    'issue_url': ISSUE_URL},
    }).encode()
    sig = 'sha256=' + hmac.new(b'lab-key', payload, hashlib.sha256).hexdigest()
    posted.clear()
    resp = client.post('/api/github-event', data=payload,
                       headers={'X-Hub-Signature-256': sig,
                                'X-GitHub-Event': 'issue_comment',
                                'Content-Type': 'application/json'})
    forwarded = {}
    if posted:
        forwarded = {k: v for k, v in posted[0][1].items()
                     if k.startswith('variables[')}
    print(f'{resp.status_code} {resp.get_data(as_text=True)!r:<30} '
          f'user={user} comment={body!r}')
    print(f'    forwarded to GitLab trigger: {forwarded if posted else "nothing"}')


CASES = [
    'openQArun PR_LABEL=lab-test TEST_TEMPLATES=fedora-42',
    'openQArun PR_LABEL=lab-test KERNEL_VERSION=6.12.40',
    'openQArun PR_LABEL=lab-test WHONIX_REPO=a;b',
    'openQArun PR_LABEL=lab-test DEFAULT_TEMPLATE=x"y',
]
for case in CASES:
    send('lab-outside-user', case)
