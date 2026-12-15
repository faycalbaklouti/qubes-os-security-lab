#!/bin/bash
set -u
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt/PR-50/live2
mkdir -p $D
cd $D
A='-H Accept:application/vnd.github+json'
curl -sS -m 30 https://api.github.com/rate_limit -o rate.json
python3 -c "import json;r=json.load(open('rate.json'))['resources']['core'];print('rate core', r['remaining'], '/', r['limit'])"
curl -sS -m 30 $A https://api.github.com/repos/QubesOS/qubes-mgmt-salt/pulls/50 -o pr.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/pulls/50/reviews?per_page=100' -o reviews.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/pulls/50/comments?per_page=100' -o review_comments.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/issues/50/comments?per_page=100' -o issue_comments.json
curl -sS -m 30 -H 'Accept: application/vnd.github.mockingbird-preview+json' 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/issues/50/timeline?per_page=100' -o timeline.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-issues/issues/11412' -o issue_11412.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-issues/issues/11412/comments?per_page=100' -o issue_11412_comments.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-issues/issues/10243/comments?per_page=100' -o issue_10243_comments.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/pulls?state=open&per_page=100' -o pulls_open.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/commits?per_page=5' -o commits_main.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/commits/81774bc788505c8347a6a9b626f45010e80535fe/status' -o status.json
curl -sS -m 30 $A 'https://api.github.com/repos/QubesOS/qubes-mgmt-salt/commits/81774bc788505c8347a6a9b626f45010e80535fe/check-runs' -o checks.json
python3 - <<'PY'
import json
def L(f):
    try: return json.load(open(f))
    except Exception as e: return {'_err': str(e)}
pr=L('pr.json')
print('PR', pr.get('number'), pr.get('state'), 'draft', pr.get('draft'), 'title:', pr.get('title'))
print(' head', pr.get('head',{}).get('sha'), 'ref', pr.get('head',{}).get('ref'), 'repo', (pr.get('head',{}).get('repo') or {}).get('full_name'))
print(' base', pr.get('base',{}).get('ref'), pr.get('base',{}).get('sha'))
print(' updated', pr.get('updated_at'), 'commits', pr.get('commits'), '+', pr.get('additions'), '-', pr.get('deletions'), 'files', pr.get('changed_files'), 'mergeable', pr.get('mergeable'), pr.get('mergeable_state'))
print(' comments', pr.get('comments'), 'review_comments', pr.get('review_comments'), 'labels', [l['name'] for l in pr.get('labels',[])], 'assignees', [a['login'] for a in pr.get('assignees',[])], 'reviewers', [a['login'] for a in pr.get('requested_reviewers',[])])
for name in ('reviews.json','review_comments.json','issue_comments.json','issue_11412_comments.json','issue_10243_comments.json'):
    d=L(name)
    print(name, 'count', len(d) if isinstance(d,list) else d)
    if isinstance(d,list):
        for c in d:
            print('   ', c.get('user',{}).get('login'), c.get('created_at') or c.get('submitted_at'), (c.get('body') or '')[:200].replace('\n',' '))
tl=L('timeline.json')
if isinstance(tl,list):
    for e in tl:
        print(' timeline', e.get('event'), (e.get('actor') or e.get('user') or e.get('author') or {}).get('login') if isinstance((e.get('actor') or e.get('user') or e.get('author') or {}),dict) else '', e.get('created_at') or e.get('submitted_at') or '', (e.get('sha') or '')[:10], ((e.get('source') or {}).get('issue') or {}).get('html_url',''))
i=L('issue_11412.json')
print('ISSUE 11412', i.get('state'), i.get('title'), 'labels', [l['name'] for l in i.get('labels',[])], 'assignees', [a['login'] for a in i.get('assignees',[])], 'comments', i.get('comments'), 'updated', i.get('updated_at'))
po=L('pulls_open.json')
for p in (po if isinstance(po,list) else []):
    print(' open PR', p['number'], p['user']['login'], p['title'], p['updated_at'])
cm=L('commits_main.json')
for c in (cm if isinstance(cm,list) else []):
    print(' main', c['sha'][:10], c['commit']['author']['date'], c['commit']['message'].splitlines()[0])
s=L('status.json'); print('status', s.get('state'), [(x['context'], x['state'], x.get('description')) for x in s.get('statuses',[])])
c=L('checks.json'); print('checks', [(x['name'], x['status'], x.get('conclusion')) for x in c.get('check_runs',[])])
PY
