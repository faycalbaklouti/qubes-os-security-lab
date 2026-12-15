set -e
mkdir -p /srv/e2e/if3/work && cd /srv/e2e/if3/work
[ -d qubes-manager ] || git clone -q https://github.com/QubesOS/qubes-manager
cd qubes-manager && git fetch -q origin && git log -1 --format='main %H %cd' origin/main && git log -1 --format='r4.3 %H %cd' origin/release4.3
echo "## diff main..release4.3 for affected files (function regions)"
git diff origin/release4.3 origin/main -- qubesmanager/clone_vm.py | head -40
git diff origin/release4.3 origin/main -- qubesmanager/qube_manager.py | grep -n "clear_threads\|threads_list" | head
git diff origin/release4.3 origin/main -- qubesmanager/settings.py | grep -n "clear_threads\|threads_list" | head
git show origin/release4.3:qubesmanager/qube_manager.py | grep -n "def clear_threads" -A24
git show origin/release4.3:qubesmanager/settings.py | grep -n "def clear_threads" -A19
git show origin/release4.3:qubesmanager/clone_vm.py | grep -n "setValidator" -A4
echo "## log style"; git log --no-merges --format='%h %an <%ae> | %s' -15 origin/main
echo "## sample body"; git log --no-merges --format='----%n%B' -4 origin/main | head -60
