set -e
dnf install -y -q xorg-x11-server-devel libxcb-devel libgbm-devel mesa-libgbm-devel libdrm-devel libasan libubsan >/dev/null 2>&1 || true
git config --global --add safe.directory '*'
cd /w/src/qubes-gui-agent-linux
for arm in base:2ff799ab85421dcbb34a2983c8c4e23dd611fc28 branch:fc714cd90bc70d0c169c7b30ac539ea0701b7ce2 revert:REVERT; do
  name=${arm%%:*} ref=${arm#*:}; d=/tmp/stub-$name; rm -rf $d
  if [ $ref = REVERT ]; then git worktree add -q -f $d fc714cd90bc70d0c169c7b30ac539ea0701b7ce2; git -C $d -c user.name=x -c user.email=x revert --no-edit HEAD >/dev/null; else git worktree add -q -f $d $ref; fi
  git archive 595931b12e8f82f4a19df717b8c04ebfaa9ab07b xf86-video-dummy/test | tar -C $d -xf -
  echo "== stub harness from 595931b on $name ($(git -C $d log --format='%h %s' -1))"
  rc=0; make -s -C $d/xf86-video-dummy/test check > /tmp/stub.out 2>&1 || rc=$?
  grep -v -E '^make|DUMMYAdjustFrame|int Base|\^~|In file included' /tmp/stub.out | tail -12
  echo "exit status $rc"
  git worktree remove -f $d
done