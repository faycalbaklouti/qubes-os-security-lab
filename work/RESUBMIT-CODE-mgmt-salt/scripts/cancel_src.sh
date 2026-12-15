cd /srv/qubes-lab/repos/qubes-core-admin || exit 0
echo "== commits adding cancel_start on main"
git log origin/main -S'cancel_start' --format='%h %ad %an %s' --date=short -- qubes/vm/qubesvm.py | tail -3
echo "== on release4.3?"
git grep -c 'cancel_start' origin/release4.3 -- qubes/vm/qubesvm.py
git grep -c 'cancel_start' v4.3.53 -- qubes/vm/qubesvm.py
echo "== failed start removes a DispVM with auto_cleanup: commits"
git log origin/main --format='%h %ad %an %s' --date=short -3 -S'Failed startup of disposable with auto_cleanup=True' -- qubes/vm/dispvm.py
git log origin/release4.3 --format='%h %ad %an %s' --date=short -8 -- qubes/vm/dispvm.py
echo "== tags"
git describe --tags origin/release4.3; git describe --tags origin/main
git tag --contains 4a97c1bf 2>/dev/null | head -5
git log -1 --format='%h %ad %s' --date=short 4a97c1bf 2>/dev/null
git log -1 --format='%h %ad %s' --date=short 3b2dcc1b 2>/dev/null
git tag --contains 3b2dcc1b 2>/dev/null | head -5
