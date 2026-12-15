set -eu
cd /srv/e2e/if3/work/qubes-manager
mkdir -p ../out
for b in 10996-clear-threads 10433-name-dot; do
  git format-patch -1 fix/$b --stdout > ../out/qubes-manager-$b.patch
  git bundle create -q ../out/qubes-manager-$b.bundle origin/main..fix/$b
  git bundle verify ../out/qubes-manager-$b.bundle 2>&1 | tail -1
  S=$(git log -1 --format=%s fix/$b)
  git log -1 --format="fix/$b %H author %an <%ae> committer %cn <%ce> sig:%G?" fix/$b; echo "  subject (${#S} chars): $S"
  git log -1 --format="  parent %P" fix/$b
done
git log -1 --format="origin/main %H %cd" origin/main
ls -la ../out; sha256sum ../out/*
