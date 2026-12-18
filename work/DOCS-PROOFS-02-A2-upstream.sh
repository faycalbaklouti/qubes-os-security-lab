#!/bin/sh
cd /srv/qubes-lab/repos || exit 1
echo "== builder-rpm: is 5c45ce33 on main, merge commit"
git -C qubes-builder-rpm log -1 --format='%H %cI' FETCH_HEAD 2>/dev/null | head -1
git -C qubes-builder-rpm branch -r --contains 5c45ce33b283b5ef3911347a61134eb0aaed1bbd 2>&1 | head -3
git -C qubes-builder-rpm log --merges --ancestry-path --format='%H %cI %an | %s' 5c45ce33b283b5ef3911347a61134eb0aaed1bbd..origin/main 2>&1 | tail -2
echo "== core-admin-client: #540 acd747bd on main? merges mentioning 540"
git -C qubes-core-admin-client branch -r --contains acd747bd6d81476fd20a16b6a8fea409363ffb0e 2>&1 | head -3
git -C qubes-core-admin-client log --format='%H %cI %an | %s' --grep='540' -5 origin/main 2>&1
git -C qubes-core-admin-client log --format='%H %cI %an | %s' -8 origin/main -- qubesadmin/tools/qvm_template.py 2>&1
echo "== core-admin-client: backupcompatibility.py changes (for #542)"
git -C qubes-core-admin-client log --format='%H %cI %an | %s' -5 origin/main -- qubesadmin/tests/backup/backupcompatibility.py 2>&1
git -C qubes-core-admin-client log --format='%H %cI %an | %s' --grep='542' -5 origin/main 2>&1
echo "== builderv2: supersedes / 273 / 274"
git -C qubes-builderv2 log --format='%H %cI %an | %s' -12 origin/main 2>&1
git -C qubes-builderv2 log --all --format='%H %cI %an | %s%n   %b' --grep='Supersedes' -6 2>&1 | head -40
echo "== builderv2 b462830d"
git -C qubes-builderv2 log -1 --format='%H %cI %an | %s%n%b' b462830d 2>&1 | head -20
git -C qubes-builderv2 branch -r --contains b462830d 2>&1 | head -3
