#!/usr/bin/env python3
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

TOKEN = open('/home/user/ghub').read().strip().split()[-1]
OTHER_PROJECT_OWNERS = ('boykopovar/', 'dfmbrollins/', 'flightlessmango/')
COMMON = '''number title body state createdAt updatedAt url author { login } labels(first: 30) { nodes { name } }
  comments(first: 100) { nodes { author { login } authorAssociation createdAt updatedAt url body } }'''
ITEM_QUERY = '''query($owner: String!, $name: String!, $number: Int!) { repository(owner: $owner, name: $name) {
  issueOrPullRequest(number: $number) {
    __typename
    ... on Issue { %s
      timelineItems(first: 50, itemTypes: [CROSS_REFERENCED_EVENT, CONNECTED_EVENT]) { nodes {
        ... on CrossReferencedEvent { source { ... on PullRequest { url state } ... on Issue { url state } } } } } }
    ... on PullRequest { %s isDraft headRefName headRefOid baseRefName mergeable
      reviews(first: 50) { nodes { author { login } authorAssociation state submittedAt body url
        comments(first: 50) { nodes { path line originalLine body createdAt author { login } url } } } }
      commits(first: 50) { nodes { commit { oid messageHeadline message authoredDate author { name email } } } }
      files(first: 100) { nodes { path additions deletions } }
      closingIssuesReferences(first: 10) { nodes { url } } } } } }''' % (COMMON, COMMON)
SEARCH_QUERY = '''query($q: String!, $after: String) { search(query: $q, type: ISSUE, first: 50, after: $after) {
  pageInfo { hasNextPage endCursor } nodes { ... on Issue { url } ... on PullRequest { url } } } }'''


def request(url, data=None, accept='application/vnd.github+json'):
    headers = {'Authorization': f'bearer {TOKEN}', 'Accept': accept, 'User-Agent': 'qubes-audit-snapshot'}
    for attempt in range(6):
        try:
            req = urllib.request.Request(url, data=data, headers=headers)
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code in (403, 429, 502, 503, 504):
                time.sleep(20 * (attempt + 1))
                continue
            raise
    raise RuntimeError(f'giving up on {url}')


def graphql(query, variables):
    body = json.dumps({'query': query, 'variables': variables}).encode()
    data = json.loads(request('https://api.github.com/graphql', data=body))
    if data.get('errors') and not data.get('data'):
        raise RuntimeError(str(data['errors'])[:300])
    return data['data']


def open_items():
    urls, after = [], None
    for kind in ('pr', 'issue'):
        after = None
        while True:
            d = graphql(SEARCH_QUERY, {'q': f'author:faycalbaklouti is:open is:{kind}', 'after': after})['search']
            urls += [n['url'] for n in d['nodes'] if n]
            if not d['pageInfo']['hasNextPage']:
                break
            after = d['pageInfo']['endCursor']
    return [u for u in urls if not any(f'github.com/{o}' in u for o in OTHER_PROJECT_OWNERS)]


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    items = open_items()
    index = []
    for url in items:
        owner, name, _, number = url.split('github.com/')[1].split('/')[:4]
        node = graphql(ITEM_QUERY, {'owner': owner, 'name': name, 'number': int(number)})['repository']['issueOrPullRequest']
        base = f'{owner}__{name}__{number}'
        if node['__typename'] == 'PullRequest':
            diff = request(f'https://api.github.com/repos/{owner}/{name}/pulls/{number}', accept='application/vnd.github.v3.diff')
            with open(os.path.join(out, base + '.diff'), 'wb') as fh:
                fh.write(diff)
        with open(os.path.join(out, base + '.json'), 'w') as fh:
            json.dump(node, fh, indent=1)
        index.append({'url': url, 'type': node['__typename'], 'title': node['title'], 'updatedAt': node['updatedAt'], 'file': base + '.json'})
    with open(os.path.join(out, 'INDEX.json'), 'w') as fh:
        json.dump({'taken_at': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), 'items': index}, fh, indent=1)
    print(f'SNAPSHOT-DONE {len(index)} items in {out}')


if __name__ == '__main__':
    main()
