#!/bin/sh
R=/srv/qubes-lab/repos
echo "=== cleanup-dispvms in core-admin-linux (main)"
git -C $R/qubes-core-admin-linux grep -n -i 'cleanup-dispvms' origin/main | cut -c1-200 | head
P=$(git -C $R/qubes-core-admin-linux ls-tree -r --name-only origin/main | grep -i 'cleanup-dispvms' | head -1)
echo "path: $P"
git -C $R/qubes-core-admin-linux show origin/main:$P
echo "=== release4.3"
git -C $R/qubes-core-admin-linux show origin/release4.3:$P 2>&1 | head -40
echo "=== ansible proxy"
git -C $R/qubes-ansible show origin/main:ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py | grep -n -E 'disp-mgmt|DISPVM_NAME_MAXLEN|add_new_vm|domains\[|kill\(|auto_cleanup|del |QubesVMNot|def |class ' | head -90
