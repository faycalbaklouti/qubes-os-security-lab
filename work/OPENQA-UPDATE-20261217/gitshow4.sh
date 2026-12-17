
cd /srv/qubes-lab/repos/qubes-core-admin
echo "== commits adding cancel_start on main"
git log -S'cancel_start' --format='%h %ad %an | %s' --date=short origin/main -- qubes/vm/qubesvm.py qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py | cat
echo "== on release4.3?"
git log -S'cancel_start' --format='%h %ad %an | %s' --date=short v4.3.55 -- qubes/vm/qubesvm.py | cat
