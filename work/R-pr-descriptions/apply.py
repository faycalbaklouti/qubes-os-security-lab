import json, sys, urllib.request

tok = open('/home/user/ghub').read().strip()
BASE = '/tmp/opencode/completion-20261212/R/'


def gql(q, v):
    r = urllib.request.Request('https://api.github.com/graphql',
                               data=json.dumps({'query': q, 'variables': v}).encode(),
                               headers={'Authorization': 'bearer ' + tok})
    d = json.load(urllib.request.urlopen(r))
    if 'errors' in d:
        raise SystemExit(d['errors'])
    return d['data']


Q = '''query($o:String!,$n:String!,$k:Int!){repository(owner:$o,name:$n){pullRequest(number:$k){
 id body headRefOid userContentEdits(first:20){totalCount}
 comments(last:20){nodes{author{login}}} reviews(last:20){nodes{author{login}}}}}}'''
M = '''mutation($id:ID!,$b:String!){updatePullRequest(input:{pullRequestId:$id,body:$b}){pullRequest{body lastEditedAt}}}'''

ME = {'faycalbaklouti', 'codecov', 'codecov-commenter'}
for spec in sys.argv[1:]:
    o, n, k = spec.split('/')
    k = int(k)
    stem = f'{n}-{k}'
    before = open(BASE + stem + '.before.md').read()
    new = open(BASE + 'new/' + stem + '.md').read().rstrip('\n')
    d = gql(Q, {'o': o, 'n': n, 'k': k})['repository']['pullRequest']
    others = {x['author']['login'] for x in d['comments']['nodes'] + d['reviews']['nodes']} - ME
    if d['body'] != before:
        print(stem, 'SKIP: live body changed since read'); continue
    if others:
        print(stem, 'SKIP: comments/reviews by', others); continue
    above = new.split('<details>')[0]
    if len(above.encode()) > 2200:
        print(stem, 'SKIP: too long', len(above.encode())); continue
    r = gql(M, {'id': d['id'], 'b': new})['updatePullRequest']['pullRequest']
    ok = r['body'] == new
    open(BASE + stem + '.after.md', 'w').write(r['body'])
    print(stem, 'edited', ok, r['lastEditedAt'], 'head', d['headRefOid'][:12], 'prior edits', d['userContentEdits']['totalCount'])
