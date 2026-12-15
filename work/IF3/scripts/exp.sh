set -eu
cd /srv/e2e/if3/work/qubes-manager
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
OLD=$(git rev-parse fix/10996-clear-threads)
git checkout -q fix/10996-clear-threads
git -c commit.gpgsign=false commit -q --amend -F ../patches/msgA.txt
NEW=$(git rev-parse HEAD)
echo "10996: tested $OLD -> reworded $NEW; tree diff lines: $(git diff $OLD $NEW | wc -l)"
git checkout -q -B r4.3/10996-clear-threads origin/release4.3
git -c commit.gpgsign=false cherry-pick -x fix/10996-clear-threads >/dev/null
echo "r4.3 10996: $(git rev-parse HEAD), tree diff vs tested r4.3 commit 802fcc9: $(git diff 802fcc96d3a567747aeda08924ed626795534ad5 HEAD | wc -l) lines"
git checkout -q --detach origin/main
mkdir -p ../out
for b in 10996-clear-threads 10433-name-dot; do
  git format-patch -q -1 fix/$b -o ../out/ --stdout > ../out/qubes-manager-$b.patch
  git bundle create -q ../out/qubes-manager-$b.bundle origin/main..fix/$b
  git bundle verify ../out/qubes-manager-$b.bundle 2>&1 | tail -1
  git log -1 --format="fix/$b %H %an <%ae> committer %cn <%ce> sig:%G? subject(%<(70,trunc)%s) len=$(git log -1 --format=%s fix/$b | wc -c)" fix/$b
  git log -1 --format="  base %H" origin/main
done
ls -la ../out
