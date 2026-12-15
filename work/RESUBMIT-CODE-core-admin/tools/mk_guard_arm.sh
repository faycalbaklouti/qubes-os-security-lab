
set -eu
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost
w=/var/tmp/rcca-arm-$1; rm -rf $w; git worktree add -q --detach $w rcca/1029; cd $w
python3 - "$2" <<'PY'
import sys
p = "qubes/vm/mix/net.py"
t = open(p).read()
line = sys.argv[1] + "\n"
assert t.count(line) == 1, line
open(p, "w").write(t.replace(line, ""))
PY
git commit -q -am "arm $1: head without one condition"
c=$(git rev-parse HEAD); cd /; git -C /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin worktree remove --force $w; echo $c
