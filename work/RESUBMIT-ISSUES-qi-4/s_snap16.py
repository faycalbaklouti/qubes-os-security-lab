import json, os, glob
R = '/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx = json.load(open(R + '/INDEX.json'))
print('taken_at', idx.get('taken_at'))
want = ['QubesOS__qubes-issues__%d' % n for n in range(11373, 11381)] + [
 'QubesOS__qubes-core-admin__1016', 'QubesOS__qubes-core-admin-linux__253', 'QubesOS__qubes-core-qubesdb__89',
 'QubesOS__qubes-core-admin__1017', 'QubesOS__qubes-core-agent-linux__710', 'QubesOS__qubes-core-agent-linux__711',
 'QubesOS__qubes-core-qrexec__261', 'QubesOS__qubes-core-qrexec__262', 'QubesOS__qubes-app-linux-usb-proxy__65',
 'QubesOS__qubes-video-companion__48']
for w in want:
    f = R + '/' + w + '.json'
    if not os.path.exists(f):
        print(w, 'MISSING from snapshot'); continue
    d = json.load(open(f))
    com = d.get('comments') or []
    if isinstance(com, dict): com = com.get('nodes', [])
    rev = d.get('reviews') or []
    if isinstance(rev, dict): rev = rev.get('nodes', [])
    def who(c):
        a = c.get('author') or c.get('user') or {}
        return a.get('login') if isinstance(a, dict) else a
    humans = [(who(c), (c.get('createdAt') or c.get('created_at') or '')[:16]) for c in com if who(c) not in ('faycalbaklouti', 'codecov', 'codecov[bot]', 'qubesos-bot')]
    hrev = [(who(c), c.get('state'), (c.get('submittedAt') or '')[:16]) for c in rev if who(c) not in ('faycalbaklouti',)]
    commits = d.get('commits') or []
    if isinstance(commits, dict): commits = commits.get('nodes', [])
    head = ''
    if commits:
        c = commits[-1]
        c = c.get('commit', c)
        head = (c.get('oid') or c.get('sha') or '')[:8]
    print(w, '|', d.get('state'), '| updated', d.get('updatedAt'), '| title:', d.get('title'), '| labels:', [l.get('name') if isinstance(l, dict) else l for l in (d.get('labels') or [])][:8], '| comments', len(com), 'other-authors', humans, '| reviews', hrev, '| head', head)
