
set -eu
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost
rm -rf /var/tmp/rcca-arm6; git worktree add -q --detach /var/tmp/rcca-arm6 rcca/1029
cd /var/tmp/rcca-arm6
python3 - <<'PY'
p = "qubes/vm/mix/net.py"
t = open(p).read()
old = "            and not self.app.vmm.offline_mode\n            and self.is_running()\n            and self.app.vmm.is_xen\n"
assert t.count(old) == 1
open(p, "w").write(t.replace(old, "            and self.is_running()\n            and self.app.vmm.is_xen\n"))
PY
git commit -q -am "arm6: head without the offline_mode condition"
c=$(git rev-parse HEAD); cd /; git -C /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin worktree remove --force /var/tmp/rcca-arm6; echo $c
