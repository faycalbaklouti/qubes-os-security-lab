#!/bin/sh
R=/srv/qubes-lab/repos/qubes-core-admin
for b in origin/main v4.3.53; do
echo "######## $b dispvm.py tags/features inheritance"
git -C $R show $b:qubes/vm/dispvm.py | grep -n -E 'tags\.(update|add)|features\.update|clone_properties|created-by' | head -12
echo "######## $b ext/admin.py created-by"
git -C $R show $b:qubes/ext/admin.py | grep -n -B4 -A10 'created-by-' | head -60
done
echo "######## policy for paranoid restore: what the restore DispVM may create"
git -C $R grep -n -E 'backup-restore' origin/main -- 'qubes-rpc-policy/*' | cut -c1-220 | head -40
