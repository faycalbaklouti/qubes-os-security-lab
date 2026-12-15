#!/usr/bin/env python3
import datetime
import json
import subprocess
import time
import urllib.error
import urllib.request

TOKEN = open('/home/user/ghub').read().strip().split()[-1]
DEST = '/srv/qubes-lab/runs/completion-20261212/STYLE-DATA-20261214'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=20', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
SINCE = '2023-12-14'
NOT_CODE = {'qubes-issues', 'qubes-attachment', 'qubes-hcl', 'updates-status-devel', 'build-commands-status'}
PR_PAGES = 4
ISSUE_PAGES = 40
BODY_CHARS, NOTE_CHARS, MSG_CHARS = 4000, 2000, 1500

PR_FIELDS = '''number title url state merged mergedAt createdAt closedAt author{login} authorAssociation mergedBy{login}
additions deletions changedFiles body labels(first:10){nodes{name}}
commits(first:5){totalCount nodes{commit{oid messageHeadline messageBody}}}
reviews(first:10){nodes{author{login} authorAssociation state body submittedAt}}
reviewThreads(first:20){nodes{path comments(first:4){nodes{author{login} authorAssociation body createdAt}}}}
comments(first:15){nodes{author{login} authorAssociation body createdAt}}'''
PR_QUERY = ('query($owner:String!,$name:String!,$after:String){rateLimit{remaining resetAt}'
            'repository(owner:$owner,name:$name){pullRequests(first:50,after:$after,orderBy:{field:UPDATED_AT,direction:DESC})'
            '{pageInfo{hasNextPage endCursor} nodes{' + PR_FIELDS + '}}}}')
ISSUE_FIELDS = '''number title url state stateReason createdAt closedAt author{login} authorAssociation body
labels(first:15){nodes{name}} comments(first:20){totalCount nodes{author{login} authorAssociation body createdAt}}'''
LINKED_PRS = ' closedByPullRequestsReferences(first:3,includeClosedPrs:true){nodes{url merged}}'
ISSUE_QUERY = ('query($after:String){rateLimit{remaining resetAt}'
               'repository(owner:"QubesOS",name:"qubes-issues"){issues(first:50,after:$after,orderBy:{field:UPDATED_AT,direction:DESC})'
               '{pageInfo{hasNextPage endCursor} nodes{' + ISSUE_FIELDS + '%s}}}}')


def request(url, payload=None):
    headers = {'Authorization': f'bearer {TOKEN}', 'Accept': 'application/vnd.github+json'}
    data = None
    if payload is not None:
        data = json.dumps(payload).encode()
        headers['Content-Type'] = 'application/json'
    for attempt in range(8):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data=data, headers=headers), timeout=120) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code not in (403, 429, 500, 502, 503, 504):
                raise
            time.sleep(min(60 * (attempt + 1), 300))
        except (urllib.error.URLError, TimeoutError):
            time.sleep(30)
    raise RuntimeError(f'no answer from {url}')


def graphql(query, variables):
    d = request('https://api.github.com/graphql', {'query': query, 'variables': variables})
    if d.get('errors') and not d.get('data'):
        raise RuntimeError(str(d['errors'])[:300])
    rate = (d.get('data') or {}).get('rateLimit') or {}
    if rate.get('remaining', 5000) < 400:
        reset = datetime.datetime.fromisoformat(rate['resetAt'].replace('Z', '+00:00')).timestamp()
        wait = max(0, reset - time.time()) + 10
        print(f'STYLE-DATA rate low ({rate["remaining"]}), waiting {int(wait)} s', flush=True)
        time.sleep(wait)
    time.sleep(1)
    return d['data']


def cut(text, limit):
    text = text or ''
    return text if len(text) <= limit else text[:limit] + f' [... {len(text) - limit} more chars]'


def login(actor):
    return actor['login'] if actor else 'ghost'


def note(c):
    return {'by': login(c['author']), 'assoc': c['authorAssociation'], 'body': cut(c['body'], NOTE_CHARS), 'at': c['createdAt']}


def pr_record(n):
    return {
        'number': n['number'], 'title': n['title'], 'url': n['url'], 'state': n['state'], 'merged': n['merged'],
        'created': n['createdAt'], 'merged_at': n['mergedAt'], 'closed': n['closedAt'],
        'author': login(n['author']), 'assoc': n['authorAssociation'], 'merged_by': login(n['mergedBy']),
        'additions': n['additions'], 'deletions': n['deletions'], 'changed_files': n['changedFiles'],
        'labels': [x['name'] for x in n['labels']['nodes']], 'body': cut(n['body'], BODY_CHARS),
        'commit_count': n['commits']['totalCount'],
        'commits': [{'oid': c['commit']['oid'][:12], 'subject': c['commit']['messageHeadline'],
                     'body': cut(c['commit']['messageBody'], MSG_CHARS)} for c in n['commits']['nodes']],
        'reviews': [{'by': login(r['author']), 'assoc': r['authorAssociation'], 'state': r['state'],
                     'body': cut(r['body'], NOTE_CHARS), 'at': r['submittedAt']} for r in n['reviews']['nodes']],
        'threads': [{'path': t['path'], 'comments': [note(c) for c in t['comments']['nodes']]} for t in n['reviewThreads']['nodes']],
        'comments': [note(c) for c in n['comments']['nodes']],
    }


def issue_record(n):
    return {
        'number': n['number'], 'title': n['title'], 'url': n['url'], 'state': n['state'], 'state_reason': n['stateReason'],
        'created': n['createdAt'], 'closed': n['closedAt'], 'author': login(n['author']), 'assoc': n['authorAssociation'],
        'labels': [x['name'] for x in n['labels']['nodes']], 'body': cut(n['body'], BODY_CHARS),
        'comment_count': n['comments']['totalCount'], 'comments': [note(c) for c in n['comments']['nodes']],
        'fixed_by': [{'url': p['url'], 'merged': p['merged']} for p in (n.get('closedByPullRequestsReferences') or {}).get('nodes', [])],
    }


def upload(path, lines):
    data = ''.join(json.dumps(x, ensure_ascii=False) + '\n' for x in lines).encode()
    subprocess.run(SSH + [f'mkdir -p {DEST}/{path.rsplit("/", 1)[0]} && cat > {DEST}/{path}.part && mv {DEST}/{path}.part {DEST}/{path} '
                          f'&& touch {DEST}/{path.rsplit(".", 1)[0]}.done'], input=data, check=True, timeout=600)


def list_repos():
    repos, page = [], 1
    while True:
        batch = request(f'https://api.github.com/orgs/QubesOS/repos?per_page=100&type=public&page={page}')
        repos += batch
        if len(batch) < 100:
            break
        page += 1
    keep = [r for r in repos if not r['archived'] and r['pushed_at'][:10] >= SINCE
            and not r['name'].startswith('build-logs') and r['name'] not in NOT_CODE]
    return keep


def collect_issues():
    query = ISSUE_QUERY % LINKED_PRS
    try:
        graphql(query, {'after': None})
    except RuntimeError:
        query = ISSUE_QUERY % ''
    out, after = [], None
    for _ in range(ISSUE_PAGES):
        page = graphql(query, {'after': after})['repository']['issues']
        out += [issue_record(n) for n in page['nodes']]
        if not page['pageInfo']['hasNextPage']:
            break
        after = page['pageInfo']['endCursor']
    upload('issues/qubes-issues.jsonl', out)
    return len(out)


def collect_prs(name):
    out, after = [], None
    for _ in range(PR_PAGES):
        repo = graphql(PR_QUERY, {'owner': 'QubesOS', 'name': name, 'after': after})['repository']
        page = repo['pullRequests']
        out += [pr_record(n) for n in page['nodes']]
        if not page['pageInfo']['hasNextPage']:
            break
        after = page['pageInfo']['endCursor']
    upload(f'prs/{name}.jsonl', out)
    return len(out)


def main():
    repos = list_repos()
    names = [r['name'] for r in sorted(repos, key=lambda r: r['pushed_at'], reverse=True)]
    inventory = [{'name': r['name'], 'fork': r['fork'], 'pushed': r['pushed_at'][:10], 'language': r['language'],
                  'size_kb': r['size'], 'default_branch': r['default_branch'], 'description': r['description']} for r in repos]
    subprocess.run(SSH + [f'mkdir -p {DEST} && cat > {DEST}/inventory.json'], input=json.dumps(inventory, indent=1).encode(), check=True, timeout=120)
    done = set(subprocess.run(SSH + [f'cd {DEST} && find . -name "*.done" | sed "s|^./||"'], capture_output=True, text=True, timeout=120).stdout.split())
    print(f'STYLE-DATA inventory: {len(names)} repos; already done: {len(done)}', flush=True)
    failed = []
    if 'issues/qubes-issues.done' not in done:
        try:
            print(f'STYLE-DATA issues: {collect_issues()}', flush=True)
        except Exception as e:
            failed.append('qubes-issues')
            print(f'STYLE-DATA-ERROR qubes-issues: {e}', flush=True)
    for i, name in enumerate(names, 1):
        if f'prs/{name}.done' in done:
            continue
        try:
            print(f'STYLE-DATA {i}/{len(names)} {name}: {collect_prs(name)} PRs', flush=True)
        except Exception as e:
            failed.append(name)
            print(f'STYLE-DATA-ERROR {name}: {e}', flush=True)
    subprocess.run(SSH + [f'echo "failed: {" ".join(failed)}" > {DEST}/COLLECT.done'], check=True, timeout=120)
    print(f'STYLE-DATA-DONE repos={len(names)} failed={len(failed)} {" ".join(failed)}', flush=True)


if __name__ == '__main__':
    main()
