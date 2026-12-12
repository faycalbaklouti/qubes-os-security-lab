#!/bin/bash
# Backport fix-9963 (2 commits) onto release4.3 and v4.3.53; gui.py needs a
# context-only adaptation there (older set_guivm_on_created_by body).
set -e
cd ~/backup-fixes-20261212/track-b-9963
L=unit-logs-v2
G="git -C /home/ubuntu/backup-fixes-20261212/track-b-9963/qubes-core-admin"
C1=$($G rev-parse fix-9963~1); C2=$($G rev-parse fix-9963)
ID="-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com"

fixgui() {
python3 - "$1" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1]) / "qubes/ext/gui.py"
s = p.read_text()
old = """        created_by = vm.app.domains[tag.partition("created-by-")[2]]
        if created_by.features.get("set-created-guivm", None):
"""
new = """        try:
            created_by = vm.app.domains[tag.partition("created-by-")[2]]
        except KeyError:
            # the creator does not exist (anymore)
            return
        if created_by.features.get("set-created-guivm", None):
"""
assert s.count(old) == 1
p.write_text(s.replace(old, new))
PY
}

# release4.3: full cherry-pick incl. tests
rm -rf r43-v2; $G worktree prune
$G worktree add -q -B fix-9963-r4.3-v2 ../r43-v2 origin/release4.3
cd r43-v2
git $ID cherry-pick $C1 >/dev/null 2>&1 || {
  git checkout -q release4.3 -- qubes/ext/gui.py 2>/dev/null || git checkout -q HEAD -- qubes/ext/gui.py
  fixgui .
  git add qubes/ext/gui.py
  GIT_EDITOR=true git $ID cherry-pick --continue >/dev/null
}
git $ID cherry-pick $C2 >/dev/null
git log --oneline -3
cd ..
{
echo "### release4.3 backport ($($G rev-parse --short origin/release4.3) + 2 commits, gui.py context adapted)"
git -C r43-v2 log --oneline -3
git -C r43-v2 diff origin/release4.3 --stat
TREE=r43-v2 ./ctr.sh /src/runtests43.sh -rA qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/vm/dispvm.py 2>&1 | grep -E '^(FAILED|ERROR) |passed|failed'
} 2>&1 | tee $L/50-release4.3-backport.log

# v4.3.53: runtime files only, for the dom0 RPM
rm -rf src-v4353; $G worktree prune
$G worktree add -q -B fix-9963v2-v4.3.53 ../src-v4353 v4.3.53
cd src-v4353
$G diff origin/main fix-9963 -- qubes/ext/admin.py qubes/vm/dispvm.py | git apply -3
fixgui .
git add -A
git $ID commit -q -m "created-by-* KeyError fix (fix-9963 commits $(git -C ../qubes-core-admin rev-parse --short $C1) + $(git -C ../qubes-core-admin rev-parse --short $C2), runtime files only) on v4.3.53 for e2e"
git diff v4.3.53 > ../$L/60-patch-applied-on-v4.3.53.diff
git log --oneline -2
