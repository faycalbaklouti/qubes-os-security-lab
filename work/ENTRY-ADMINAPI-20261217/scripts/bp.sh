
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
echo "#### diff 85 policy 4.3 -> main"; diff <email>/qubes-rpc-policy/85-admin-backup-restore.policy qubes-core-admin@main/qubes-rpc-policy/85-admin-backup-restore.policy
echo "#### 1b1e456b"; git -C /srv/qubes-lab/repos/qubes-core-admin show --stat --format='%h %ad %cd %an%n%s%n%b' 1b1e456b | head -30
git -C /srv/qubes-lab/repos/qubes-core-admin show 1b1e456b -- qubes-rpc-policy qubes/api qubes/ext | head -150
echo "#### client side (core-admin-client) paranoid restore pool"; grep -rn 'CreateInPool' qubes-core-admin-client@main/qubesadmin/backup/ qubes-core-admin-client@main/qubesadmin/tools/qvm_backup_restore.py 2>/dev/null | head
echo "#### lanes mentioning 1b1e456b or CreateInPool with backup"; cd /srv/qubes-lab/runs/completion-20261212; grep -rlE '1b1e456b|restoring into a selected pool|CreateInPool' --include='*.md' --include='*.txt' --include='*.json' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -20
