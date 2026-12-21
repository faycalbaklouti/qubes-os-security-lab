
import json
d=json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json'))
items=d.get('items') or d.get('entries') or d
if isinstance(items, dict): items=list(items.values())
want={'QubesOS/qubes-core-admin/pull/1000','QubesOS/qubes-gui-daemon/pull/198','QubesOS/qubes-core-admin/pull/999','QubesOS/qubes-core-agent-linux/pull/704','QubesOS/qubes-issues/issues/11325','QubesOS/qubes-issues/issues/11318','QubesOS/qubes-issues/issues/11368','QubesOS/qubes-issues/issues/11319','QubesOS/qubes-issues/issues/11321','QubesOS/qubes-vmm-xen/pull/226','QubesOS/qubes-issues/issues/11354'}
print('taken', d.get('taken_at'), 'n', len(items))
seen=set()
for it in items:
    u=it.get('url','').replace('https://github.com/','')
    if u in want:
        seen.add(u); print(u, it.get('state'), it.get('updatedAt'), it.get('title')[:70])
print('not in snapshot (closed or not ours):', sorted(want-seen))
