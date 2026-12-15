import json, sys
base = '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt/PR-50/live/'
for name in ('pr48_issue_comments.json', 'pr48_reviews.json', 'pr49_issue_comments.json', 'pr49_reviews.json'):
    data = json.load(open(base + name))
    print('########', name, len(data))
    for c in data:
        user = (c.get('user') or {}).get('login')
        when = c.get('created_at') or c.get('submitted_at')
        body = (c.get('body') or '').strip()
        if user in ('github-actions[bot]', 'codecov[bot]'):
            continue
        if user == 'qubesos-bot' or user == 'openqa-bot' or 'OpenQA test summary' in body[:200]:
            print('---', user, when, '(bot summary, %d chars)' % len(body))
            continue
        print('---', user, when, c.get('state', ''))
        print(body[:2500])
