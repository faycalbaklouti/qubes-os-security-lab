#!/bin/sh
R=/srv/qubes-lab/repos
echo "=== who has cleanup-dispvms"
for r in qubes-core-admin qubes-core-admin-linux qubes-core-admin-client qubes-desktop-linux-common; do
  [ -d $R/$r ] || continue
  git -C $R/$r grep -n -i 'cleanup-dispvms\|cleanup_dispvms' origin/HEAD 2>/dev/null | cut -c1-220 | head -8
done
P=$(git -C $R/qubes-core-admin ls-tree -r --name-only origin/main | grep -i 'cleanup-dispvms' | head -1)
echo "path in core-admin: $P"
[ -n "$P" ] && git -C $R/qubes-core-admin show origin/main:$P
echo "=== ansible proxy 440-470 and 540-553"
git -C $R/qubes-ansible show origin/main:ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py | sed -n '354,360p;441,470p;536,553p'
echo "=== ansible log for that function"
git -C $R/qubes-ansible log --format='%h %ad %an | %s' --date=short -5 origin/main -- ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
