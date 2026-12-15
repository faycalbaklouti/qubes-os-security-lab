#!/bin/bash
set -u
cd /srv/qubes-lab/runs/completion-20261212/EXP-U28-ver
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
if [ ! -d qubes-doc/.git ]; then git clone -q https://github.com/QubesOS/qubes-doc.git qubes-doc; fi
cd qubes-doc
git fetch -q origin
git checkout -q --detach origin/main
echo "MAIN_HEAD=$(git rev-parse HEAD) $(git log -1 --format='%cI %s')"
git cat-file -t 43dfee9c459220c6460312505deecd9e7cc1e681 && echo "lane base 43dfee9c present: $(git log -1 --format='%cI %s' 43dfee9c)"
echo "== commits on main after the lane base:"
git log --oneline 43dfee9c..HEAD | cat
echo "== files of interest changed since the lane base:"
git diff --stat 43dfee9c..HEAD -- user/security-in-qubes/firewall.rst user/how-to-guides/backup-emergency-restore-v4.rst user/how-to-guides/how-to-back-up-restore-and-migrate.rst user/advanced-topics/rpc-policy.rst project-security/verifying-signatures.rst user/downloading-installing-upgrading/upgrade/4_3.rst | cat
echo "== requirements / rtd config:"
ls; cat requirements.txt 2>/dev/null; cat .readthedocs.yaml 2>/dev/null
du -sh .git
