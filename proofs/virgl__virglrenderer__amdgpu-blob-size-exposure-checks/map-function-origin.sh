#!/bin/sh
# Shows where the message that the advisory's library check counts comes from:
# the commit that added it, the function it is in, the releases that contain the
# commit, the build rule for its file, the logging macro around it, and the
# default of the renderer option. Needs git and network access. Takes an existing
# virglrenderer clone as an optional argument; otherwise it clones one into a
# temporary directory and removes it at the end.
set -u
date -u +%FT%TZ
if [ $# -ge 1 ]; then
  cd "$1" && git fetch -q origin
else
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  git clone -q https://gitlab.freedesktop.org/virgl/virglrenderer.git "$tmp/vr" && cd "$tmp/vr"
fi
echo "main is $(git rev-parse origin/main)"
m='DRM_AMDGPU_GEM_MMAP failed'
echo "\$ git log --format='%h %ad %s' --date=short -S '$m' origin/main -- src/drm/amdgpu"
git log --format='%h %ad %s' --date=short -S "$m" origin/main -- src/drm/amdgpu
echo "\$ git grep -c '$m' 471447c8b35d~1 -- src"
git grep -c "$m" 471447c8b35d~1 -- src
echo "(exit $?: no match before that commit)"
echo "\$ git grep -n -p '$m' 1.3.0 origin/main -- src"
git grep -n -p "$m" 1.3.0 origin/main -- src
echo "\$ git tag --contains 471447c8b35d"
git tag --contains 471447c8b35d
echo "\$ git show 1.3.0:src/meson.build | grep -n -A2 'if with_drm_amdgpu'"
git show 1.3.0:src/meson.build | grep -n -A2 'if with_drm_amdgpu'
echo "\$ git show 1.3.0:src/drm/amdgpu/amdgpu_renderer.c | sed -n '/^#if 0/,/^#endif/{p;/^#endif/q}'"
git show 1.3.0:src/drm/amdgpu/amdgpu_renderer.c | sed -n '/^#if 0/,/^#endif/{p;/^#endif/q}'
echo "\$ git show 1.3.0:src/drm/drm_util.h | grep -n -E '^#(if|ifdef|ifndef|else|endif)|define drm_err'"
git show 1.3.0:src/drm/drm_util.h | grep -n -E '^#(if|ifdef|ifndef|else|endif)|define drm_err'
echo "\$ git show origin/main:src/drm/drm_util.h | grep -n 'define drm_err'"
git show origin/main:src/drm/drm_util.h | grep -n 'define drm_err'
echo "\$ git show 1.3.0:meson_options.txt | grep -A3 \"'drm-renderers'\""
git show 1.3.0:meson_options.txt | grep -A3 "'drm-renderers'"
