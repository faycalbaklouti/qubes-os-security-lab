set -eu
cd /srv/e2e/if3/work/qubes-manager
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
git checkout -q -B fix/10433-name-dot origin/main
git apply --index ../patches/B.patch
git -c commit.gpgsign=false commit -q -F ../patches/msgB.txt
git log -1 --format='%H %an <%ae> | %cn <%ce> | %G? | %s'
git checkout -q -B r4.3/10433-name-dot origin/release4.3
git -c commit.gpgsign=false cherry-pick -x fix/10433-name-dot >/dev/null && echo "cherry-pick onto release4.3 OK: $(git log -1 --format=%H)"
git checkout -q --detach origin/main
