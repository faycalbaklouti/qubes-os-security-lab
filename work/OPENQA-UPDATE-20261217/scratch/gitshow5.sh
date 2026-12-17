
cd /srv/qubes-lab/repos/qubes-core-admin
echo "== PR 867 commits (42db3060)"
git log --format='%h %ad %an | %s' --date=short 42db3060^1..42db3060^2 | cat
echo "== merge that brought 9bb1f6d8 to main"
for m in $(git log --merges --ancestry-path --format='%h' 9bb1f6d8..origin/main | tail -5); do git log -1 --format='%h %ad %s' --date=iso $m; done
echo "== 9bb1f6d8"
git show --stat --format='%H%nAuthor: %an%nDate: %ad%n%n%B' 9bb1f6d8 | cat
git show --format= 9bb1f6d8 -- qubes/vm/qubesvm.py qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py | cat
