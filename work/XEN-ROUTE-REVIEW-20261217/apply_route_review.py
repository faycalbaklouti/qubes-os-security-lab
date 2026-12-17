import hashlib, json, os, shutil, sys
def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()
rows = json.load(open(sys.argv[1]))
bad = 0
for r in rows:
    problems = []
    if sha(r['planned']) != r['expected_before']:
        problems.append('planned file changed since the review: ' + sha(r['planned']))
    if sha(r['item']) != r['item_live_sha']:
        problems.append('item changed since it was read: ' + sha(r['item']))
    if sha(r['final']) != r['final_sha']:
        problems.append('final copy has the wrong bytes')
    if os.path.exists(r['prev']):
        problems.append('previous-mail name already exists: ' + r['prev'])
    if problems:
        bad += 1
        print('SKIP', r['id'], '; '.join(problems))
        continue
    shutil.copy2(r['planned'], r['prev'])
    tmp = r['planned'] + '.tmp-route-review'
    shutil.copyfile(r['final'], tmp)
    os.replace(tmp, r['planned'])
    itmp = r['item'] + '.tmp-route-review'
    shutil.copyfile(r['item_after'], itmp)
    json.load(open(itmp))
    os.replace(itmp, r['item'])
    d = json.load(open(r['item']))
    ok = sha(r['planned']) == d['mail_sha256'] == r['final_sha'] and sha(r['prev']) == r['expected_before']
    print('DONE' if ok else 'MISMATCH', r['id'], 'planned', sha(r['planned'])[:12], 'item mail_sha256', d['mail_sha256'][:12], 'prev', os.path.basename(r['prev']), sha(r['prev'])[:12])
    bad += 0 if ok else 1
print('APPLY-RESULT', 'ok' if not bad else f'{bad} problem(s)')
