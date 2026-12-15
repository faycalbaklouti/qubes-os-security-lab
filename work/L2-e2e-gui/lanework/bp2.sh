set -e
L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src/qubes-desktop-linux-manager
# 366: code applies; the test file does not exist on release4.3
git checkout -q -f -B bp366 v4.3.26
git cherry-pick -x pr366 >/dev/null 2>&1 || { git rm -q qui/tests/test_device_widget.py; GIT_EDITOR=true git cherry-pick --continue >/dev/null; }
# 363: only the import block conflicts
git checkout -q -f -B bp363 v4.3.26
git cherry-pick -x pr363 >/dev/null 2>&1 || {
  for f in $(git diff --name-only --diff-filter=U); do
    if [ $f = qui/updater/progress_page.py ]; then
      python3 - $f <<'PY'
import re,sys
p=sys.argv[1]; s=open(p).read()
s=re.sub(r'<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n', lambda m: m.group(1)+('import math\n' if 'import math' in m.group(2) and 'import math' not in m.group(1) else ''), s, flags=re.S)
open(p,'w').write(s)
PY
    else git checkout -q --ours $f; fi; git add $f; done
  GIT_EDITOR=true git cherry-pick --continue >/dev/null; }
# 365: same import conflict pattern in progress_page.py; tests kept from release4.3
git checkout -q -f -B bp365 v4.3.26
git cherry-pick -x pr365 >/dev/null 2>&1 || {
  for f in $(git diff --name-only --diff-filter=U); do git checkout -q --ours $f; git add $f; done
  GIT_EDITOR=true git cherry-pick --continue >/dev/null; }
for n in 363 365 366; do echo "== dlm bp$n vs PR code diff (should be empty except tests/imports):"; diff <(git diff $(git merge-base pr$n origin/main) pr$n -- . ':!*tests*' | grep '^[+-][^+-]') <(git diff v4.3.26 bp$n -- . ':!*tests*' | grep '^[+-][^+-]') && echo "   identical +/- lines"; done
cd $L/src/qubes-core-admin-client
git checkout -q -f -B bp544 origin/release4.3
git cherry-pick -x pr544 >/dev/null 2>&1 || { for f in $(git diff --name-only --diff-filter=U); do git checkout -q --ours $f; git add $f; done; GIT_EDITOR=true git cherry-pick --continue >/dev/null; }
echo "== cac bp544:"; diff <(git diff pr544~1 pr544 -- . ':!*tests*' | grep '^[+-][^+-]') <(git diff origin/release4.3 bp544 -- . ':!*tests*' | grep '^[+-][^+-]') && echo "   identical +/- lines"
cd $L/src/qubes-manager; echo "== qm bp484: $(git diff --stat origin/release4.3 bp484 | tail -1)"
