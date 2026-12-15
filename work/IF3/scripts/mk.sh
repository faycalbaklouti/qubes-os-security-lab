set -eu
cd /srv/e2e/if3/work/qubes-manager
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
git fetch -q origin
for x in "A 10996-clear-threads" "B 10433-name-dot"; do set -- $x
  git checkout -q -B fix/$2 origin/main
  git apply --index ../patches/$1.patch
  git -c commit.gpgsign=false commit -q -F ../patches/msg$1.txt
  git log -1 --format='%H %an <%ae> | %cn <%ce> | %G? | %s' 
  git show --stat --format= HEAD
  # 4.3 build branch: same commit on release4.3 (the version installed in the lab)
  git checkout -q -B r4.3/$2 origin/release4.3
  git -c commit.gpgsign=false cherry-pick -x fix/$2 >/dev/null && echo "cherry-pick onto release4.3 OK: $(git log -1 --format=%H)" || { git cherry-pick --abort; echo "cherry-pick onto release4.3 FAILED"; }
done
git checkout -q --detach origin/main
git branch -vv | grep -E "fix/|r4.3/"
