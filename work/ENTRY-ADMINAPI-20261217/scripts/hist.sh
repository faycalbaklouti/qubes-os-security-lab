
set -u
R=/srv/qubes-lab/repos/qubes-core-admin
echo "#### merge-base main release4.3"; mb=$(git -C $R merge-base origin/main origin/release4.3); git -C $R log -1 --format='%h %ad %s' --date=short $mb
echo "#### main commits touching qubes/api or ext/admin.py or ext/gui.py since merge-base"
git -C $R log --format='%h %ad %an %s' --date=short $mb..origin/main -- qubes/api qubes/ext/admin.py qubes/ext/gui.py qubes/ext/audio.py qubes/ext/core_features.py qubes/ext/services.py qubes/ext/supported_features.py qubes/ext/windows.py qubes/ext/utils.py qubes/ext/backup_restore.py qubes/ext/relay.py qubes-rpc-policy | head -80
echo "#### release4.3 commits since merge-base on same paths"
git -C $R log --format='%h %ad %an %s' --date=short $mb..origin/release4.3 -- qubes/api qubes/ext qubes-rpc-policy | head -40
echo "#### ext list"; ls /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src/qubes-core-admin@main/qubes/ext/ ; echo; ls /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src/<email>/qubes/ext/
