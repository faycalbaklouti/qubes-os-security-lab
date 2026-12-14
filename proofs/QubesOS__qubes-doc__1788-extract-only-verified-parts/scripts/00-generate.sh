#!/bin/bash
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
REPO=$1; HEAD_REV=$2
PAGE=user/how-to-guides/backup-emergency-restore-v4.rst
VM=$(tar -i -tf $(ls c/qubes-2* | head -1) | grep 'private.img.000.enc' | cut -d/ -f1)
MAIN=$(git -C $REPO rev-parse origin/main)
git -C $REPO branch -q -f doc-check-reverted $HEAD_REV
git -C $REPO worktree remove --force $W/wt-reverted 2>/dev/null
git -C $REPO worktree add -q $W/wt-reverted doc-check-reverted
GIT_MASTER=1 git -C $W/wt-reverted revert --no-edit HEAD > /dev/null
REVERTED=$(git -C $REPO rev-parse doc-check-reverted)
git -C $REPO worktree remove --force $W/wt-reverted
echo "page as written: qubes-doc main $MAIN (tree $(git -C $REPO rev-parse $MAIN^{tree}))"
echo "with this change: commit $(git -C $REPO rev-parse $HEAD_REV) (tree $(git -C $REPO rev-parse $HEAD_REV^{tree})), parent $(git -C $REPO rev-parse $HEAD_REV^)"
echo "change reverted: git revert of that commit, $REVERTED (tree $(git -C $REPO rev-parse $REVERTED^{tree})): $([ "$(git -C $REPO rev-parse $REVERTED^{tree})" = "$(git -C $REPO rev-parse $MAIN^{tree})" ] && echo 'the same tree as main' || echo 'NOT the tree of main')"
echo "backup directory of the test qube in these backups: $VM/ (the page's example says vm123/)"
rm -rf cmds; mkdir cmds
for arm in page:$MAIN changed:$HEAD_REV reverted:$REVERTED; do
  name=${arm%%:*}; rev=${arm#*:}
  git -C $REPO show $rev:$PAGE > cmds/$name.rst
  for v in gz nogz bz2 wrongdir; do
    mkdir -p cmds/$name/$v
    case $v in
    gz)       s6=(); s8=("vm123/=$VM/");;
    nogz)     s6=('gzip -d < "$tmp" | tar -xv=tar -xv < "$tmp"' ' | gzip -d='); s8=("vm123/=$VM/" ' | gzip -d=');;
    bz2)      s6=('gzip -d=bzip2 -d'); s8=("vm123/=$VM/" 'gzip -d=bzip2 -d');;
    wrongdir) s6=(); s8=("vm123/=vm999/");;
    esac
    python3 scripts/page-commands.py cmds/$name.rst 6 "${s6[@]}" > cmds/$name/$v/step6.sh
    python3 scripts/page-commands.py cmds/$name.rst 8 "${s8[@]}" > cmds/$name/$v/step8.sh
  done
done
git -C $REPO branch -q -D doc-check-reverted
echo
echo "The commands under test are taken from the page's own code blocks at each commit (scripts/page-commands.py):"
echo "the prompt and the example output are dropped, vm123/ becomes $VM/, and an echo of the exit status follows each command."
for name in page changed reverted; do
  for s in 6 8; do
    echo "--- $name, step $s (sha256 $(sha256sum cmds/$name/gz/step$s.sh | cut -c1-16)):"; sed -e 's/^/    /' cmds/$name/gz/step$s.sh
  done
done
echo "--- for the backup made with --no-compress, 'gzip -d' is taken out, e.g. changed step 6 and step 8:"
grep -h -E 'tar -xv' cmds/changed/nogz/step6.sh cmds/changed/nogz/step8.sh | sed -e 's/^/    /'
echo "--- for the backup made with --compress-filter bzip2, 'gzip -d' becomes 'bzip2 -d', as the page's note says, e.g. changed step 6 and step 8:"
grep -h -E 'tar -xv' cmds/changed/bz2/step6.sh cmds/changed/bz2/step8.sh | sed -e 's/^/    /'
echo "page and reverted commands identical: $(diff -r -q cmds/page cmds/reverted > /dev/null && echo yes || echo NO)"
