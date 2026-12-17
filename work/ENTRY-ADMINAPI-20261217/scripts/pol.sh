
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
for br in main release4.3; do
 echo "######## BRANCH $br"
 for f in qubes-core-admin@$br/qubes-rpc-policy/90-admin-default.policy.header qubes-core-admin@$br/qubes-rpc-policy/85-admin-backup-restore.policy qubes-core-admin@$br/qubes-rpc-policy/91-admin-default-deny.policy qubes-core-admin@$br/qubes-rpc-policy/admin-global-ro qubes-core-admin@$br/qubes-rpc-policy/admin-global-rwx qubes-core-admin@$br/qubes-rpc-policy/admin-local-ro qubes-core-admin@$br/qubes-rpc-policy/admin-local-rwx qubes-core-admin@$br/qubes-rpc-policy/admin.vm.Console.policy qubes-core-admin@$br/qubes-rpc-policy/admin.vm.volume.Import.policy qubes-core-admin@$br/qubes-rpc-policy/admin.vm.volume.ImportWithSize.policy qubes-core-admin@$br/qubes-rpc-policy/policy.RegisterArgument.policy qubes-core-qrexec@$br/policy.d/35-compat.policy qubes-core-qrexec@$br/policy.d/90-admin-policy-default.policy qubes-core-qrexec@$br/policy.d/include/admin-policy-ro qubes-core-qrexec@$br/policy.d/include/admin-policy-rwx qubes-core-admin-addon-whonix@$br/qubes-rpc-policy/80-whonix.policy; do
   echo "==== $f"; grep -vE '^\s*(#|$)' $f 2>&1 | head -60
 done
done
