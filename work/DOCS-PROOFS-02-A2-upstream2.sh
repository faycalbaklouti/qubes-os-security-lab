#!/bin/sh
cd /srv/qubes-lab/repos || exit 1
echo "== builder-rpm merges with pr/161"
git -C qubes-builder-rpm log --merges --format='%H %cI %an | %s' --grep='pr/161' origin/main 2>&1 | head
git -C qubes-builder-rpm log --merges --ancestry-path --reverse --format='%H %cI %an | %s' 5c45ce33b283b5ef3911347a61134eb0aaed1bbd..origin/main 2>&1 | head -2
git -C qubes-builder-rpm log -3 --format='%H %P %cI %an | %s' 5c45ce33b283b5ef3911347a61134eb0aaed1bbd 2>&1
echo "== 38dc70db"
git -C qubes-core-admin-client show --stat --format='%H %an %cI%n%s%n%b' 38dc70db 2>&1 | head -20
git -C qubes-core-admin-client show 38dc70db 2>&1 | grep -E '^[-+].*environ' | head -12
echo "== JUDGE-QUEUE hits"
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
ls
for k in 'builderv2#274' 'builderv2/pull/274' copy-out-isolation 11120 usb-import 10313 10960 publish-state host-git 1962 agent-filter selinux-ssh-add-option empty-key-login; do
  echo "--- $k"; grep -rl -- "$k" items claimed done held 2>/dev/null | head -6
done
