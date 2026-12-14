#!/usr/bin/python3
"""Print public facts about who decides what a publish:repo archive contains.

Only anonymous GET requests to gitlab.com and api.github.com, and
git ls-remote. No pull request is opened and no pipeline is started.
"""

import datetime
import json
import subprocess
import time
import urllib.error
import urllib.request

GITLAB = 'https://gitlab.com/api/v4/projects/QubesOS%2F'
GITHUB = 'https://api.github.com/repos/QubesOS/'
# repository: pull requests to look at (the first one also for sections 2, 3)
SAMPLE = {
    'qubes-core-admin': [1036, 1031, 921],
    'qubes-core-qrexec': [263, 262],
    'qubes-linux-kernel': [1432],
}


def get(url):
    print('GET ' + url)
    request = urllib.request.Request(url, headers={'User-Agent': 'curl/8'})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.loads(response.read())
    except urllib.error.HTTPError as error:
        print('  HTTP %d' % error.code)
        return None
    finally:
        time.sleep(0.3)


def show(obj, keys):
    if obj is not None:
        print('  ' + json.dumps({key: obj.get(key) for key in keys}))


def ls_remote(url, ref):
    print('$ git ls-remote %s %s' % (url, ref))
    out = subprocess.run(['git', 'ls-remote', url, ref], capture_output=True,
                         text=True, timeout=120).stdout.strip()
    print('  ' + out)
    return out.split()[0] if out else ''


print('# Collected %s UTC' % datetime.datetime.now(datetime.timezone.utc)
      .strftime('%Y-%m-%d %H:%M'))
print()
print('# 1. No custom CI configuration path: a pipeline takes its jobs from')
print('#    the .gitlab-ci.yml of the commit it builds.')
for repo in SAMPLE:
    show(get(GITLAB + repo), ['path_with_namespace', 'ci_config_path'])
print()
print('# 2. A bot mirrors a pull request to the GitLab branch pr-<number>:')
print('#    a merge of the head of the pull request into its base branch.')
for repo, numbers in SAMPLE.items():
    number = numbers[0]
    ls_remote('https://github.com/QubesOS/' + repo,
              'refs/pull/%d/head' % number)
    commit = ls_remote('https://gitlab.com/QubesOS/%s.git' % repo,
                       'refs/heads/pr-%d' % number)
    show(get(GITLAB + repo + '/repository/commits/' + commit),
         ['title', 'author_name', 'parent_ids'])
print()
print('# 3. The pr-<number> branches are not protected.')
for repo, numbers in SAMPLE.items():
    show(get(GITLAB + repo + '/repository/branches/pr-%d' % numbers[0]),
         ['name', 'protected'])
print()
print('# 4. The first pipeline of the branch starts seconds after the pull')
print('#    request is opened, also when the account of its author has no')
print('#    association with the repository (NONE). CONTRIBUTOR means an')
print('#    earlier commit in the repository, not membership.')
for repo, numbers in SAMPLE.items():
    for number in numbers:
        show(get(GITHUB + '%s/pulls/%d' % (repo, number)),
             ['number', 'author_association', 'created_at'])
        pipelines = get(GITLAB + repo + '/pipelines?ref=pr-%d' % number
                        + '&order_by=id&sort=asc&per_page=1')
        if pipelines:
            show(pipelines[0], ['ref', 'source', 'created_at'])
print()
print('# 5. The CI configuration is a file of the repository; it includes')
print('#    the shared job definitions and can replace any of them.')
url = ('https://raw.githubusercontent.com/QubesOS/qubes-core-admin/main/'
       '.gitlab-ci.yml')
print('GET ' + url)
with urllib.request.urlopen(url, timeout=60) as response:
    lines = response.read().decode().splitlines()
start = lines.index('include:')
for line in lines[start:start + 7]:
    print('  ' + line)
