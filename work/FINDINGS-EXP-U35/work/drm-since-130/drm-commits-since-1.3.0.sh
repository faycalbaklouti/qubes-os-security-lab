#!/bin/sh
# Lists the commits under src/drm that virglrenderer's main has and the 1.3.0 release lacks,
# and says for the two fixes named in the note whether any release contains them.
set -u
date -u +%FT%TZ
rm -rf vr
git clone -q --filter=blob:none https://gitlab.freedesktop.org/virgl/virglrenderer.git vr
echo "main is $(git -C vr rev-parse HEAD); 1.3.0 is $(git -C vr rev-parse 1.3.0^{commit})"
echo '$ git log --format="%h %cs %s" 1.3.0..9dd172116e79 -- src/drm'
git -C vr log --format='%h %cs %s' 1.3.0..9dd172116e79 -- src/drm
echo "(end of list; $(git -C vr rev-list --count 1.3.0..9dd172116e79 -- src/drm) commits)"
for c in 9368c896 375e6cb9; do
  echo "\$ git merge-base --is-ancestor $c 1.3.0"
  if git -C vr merge-base --is-ancestor "$c" 1.3.0; then echo "in 1.3.0"; else echo "not in 1.3.0"; fi
  echo "\$ git tag --contains $c"
  git -C vr tag --contains "$c"
  echo '(end of list)'
done
rm -rf vr
