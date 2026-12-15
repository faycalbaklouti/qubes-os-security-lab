#!/bin/sh
set -eu
L=/srv/lanes/RESUBMIT-CODE-core-qrexec
BUNDLE=$L/PR-263/qubes-core-qrexec-263-rev.bundle
BASE=af105736920a03d5ad1baa4c0406c67578404d20
BRANCH=fix/remotevm-transport-target
cd $L/repo
test -z "$(git status --short)"
rm -f "$BUNDLE"
git bundle create "$BUNDLE" "$BASE..$BRANCH"
git bundle verify "$BUNDLE"
git bundle list-heads "$BUNDLE"
rm -rf $L/tmp/bundle-check
git clone -q --no-hardlinks $L/repo-main $L/tmp/bundle-check
cd $L/tmp/bundle-check
echo "fresh clone of main: $(git rev-parse HEAD)"
git fetch -q "$BUNDLE" "$BRANCH"
echo "commit  $(git rev-parse FETCH_HEAD)"
echo "tree    $(git rev-parse 'FETCH_HEAD^{tree}')"
echo "parent  $(git rev-parse 'FETCH_HEAD^')"
echo "commits in the bundle on top of main: $(git rev-list --count HEAD..FETCH_HEAD)"
git log -1 --format='author    %an <%ae> %aI%ncommitter %cn <%ce> %cI%nsignature [%G?]%ntrailers  [%(trailers:only,separator=%x2C )]' FETCH_HEAD
git diff --shortstat HEAD FETCH_HEAD
git log -1 --format=%B FETCH_HEAD | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' > $L/tmp/bundle-msg.txt
diff $L/tmp/bundle-msg.txt $L/PR-263/commit-msg.txt && echo "message equals PR-263/commit-msg.txt"
git diff HEAD FETCH_HEAD > $L/tmp/bundle.diff
git -C $L/repo diff $BASE $BRANCH > $L/tmp/repo.diff
cmp $L/tmp/bundle.diff $L/tmp/repo.diff && echo "diff in the bundle equals the diff in the checkout"
cd $L && rm -rf tmp/bundle-check tmp/bundle-msg.txt tmp/bundle.diff tmp/repo.diff
sha256sum "$BUNDLE"
ls -la "$BUNDLE"
