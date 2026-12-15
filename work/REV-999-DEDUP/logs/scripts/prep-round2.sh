#!/bin/bash
# After the commit for main changed (one test removed, one renamed, one comment, new subject): bring the trees that
# depend on it in line. The backport that was built into the live-tested package stays reachable as bp4353-tested.
# usage: prep-round2.sh   (on the lane host; git only, no tests)
set -eu
W=/srv/lanes/REV-999-DEDUP/tmp/work
NEW=$(git -C $W/rev rev-parse HEAD)
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
echo "commit for main: $NEW tree $(git -C $W/rev rev-parse HEAD^{tree})"
echo "upstream now: $(git -C $W/qca ls-remote origin refs/heads/main refs/heads/release4.3 refs/pull/999/head refs/pull/1036/head | tr '\t\n' '  ')"

git -C $W/qca branch -f bp4353-tested 434fe072e932662154d4045b588f4cebc5211dba
git -C $W/qca branch -f bp43head-round1 f7a879a363165beeb76d68f1d23d2fcc2ffedebe
git -C $W/qca branch -f rev999-plus-1036-round1 f57d93996fc2e3edbad6de233770ba1ecc0ac77f

for wt in bp4353 bp43head; do
  test -z "$(git -C $W/$wt status --short)"
  python3 - $W/$wt/qubes/tests/vm/mix/net.py <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old1 = '''    def test_190_domain_load_firewall(self):
        vm = self.get_vm()
        vm.fire_event("domain-load")
        self.assertIsNotNone(vm._firewall)

    def test_191_domain_load_firewall_broken(self):
'''
new1 = '''    def test_190_domain_load_firewall_broken(self):
'''
old2 = "            # starting the qube must still fail, not use the default rules\n"
new2 = "            # using the firewall must still fail, not give the default rules\n"
assert s.count(old1) == 1 and s.count(old2) == 1, (s.count(old1), s.count(old2))
open(p, "w").write(s.replace(old1, new1).replace(old2, new2))
PY
  { cat $W/commit-msg.txt; echo; echo "(cherry picked from commit $NEW)"; } > $W/.bp-msg.txt
  git -C $W/$wt add qubes/tests/vm/mix/net.py
  git -C $W/$wt -c commit.gpgsign=false commit -q --amend -F $W/.bp-msg.txt
  rm -f $W/.bp-msg.txt
  echo "$wt: $(git -C $W/$wt log -1 --format='%H %s') on $(git -C $W/$wt describe --tags --always HEAD~1), author $(git -C $W/$wt log -1 --format='%an <%ae>'), committer $(git -C $W/$wt log -1 --format='%cn <%ce>')"
done
echo "tested backport vs refreshed backport (bp4353-tested..bp4353):"
git -C $W/qca diff --stat bp4353-tested bp4353 | cat

test -z "$(git -C $W/stack1036 status --short)"
git -C $W/stack1036 reset -q --hard $NEW
git -C $W/stack1036 -c commit.gpgsign=false cherry-pick origin/pr/1036 >/dev/null
echo "stack1036: $(git -C $W/stack1036 log -1 --format='%H %s') parent $(git -C $W/stack1036 rev-parse --short HEAD~1)"
echo PREP-DONE
