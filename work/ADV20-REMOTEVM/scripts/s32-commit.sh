set -eu
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
mkdir -p /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches
git add qrexec/policy/parser.py qrexec/tests/policy/parser.py
git commit -q -F /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/scripts/commit-msg.txt
git log -1 --format='main fix: %H%n tree %T%n parent %P%n author %an <%ae>%n committer %cn <%ce>%n sig [%G?]'
git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches/remotevm-transport-target-main.patch
git bundle create /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches/remotevm-transport-target-main.bundle origin/main..fix/remotevm-transport-target 2>&1 | tail -1
echo "--- 4.3 backport"
git checkout -q -B fix/remotevm-transport-target-r43 v4.3.15
ls qrexec/tests | head -20
python3 /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/scripts/apply-fix.py .
git add -A qrexec
git commit -q -F /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/scripts/commit-msg.txt
git log -1 --format='r43 fix: %H%n parent %P (v4.3.15)'
git diff --stat HEAD~1
git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches/remotevm-transport-target-r43.patch
git diff HEAD~1 -- qrexec/policy/parser.py
git checkout -q fix/remotevm-transport-target
sha256sum /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches/*
wc -c /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/patches/*
