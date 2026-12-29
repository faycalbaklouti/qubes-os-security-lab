#!/bin/bash
# Usage: check_upstream_apply.sh PATCH   (run from anywhere)
set -u
P=$1; W=<workdir>
cd $W/src-libvirt
echo "libxl_driver.c blobs: master-base=$(git rev-parse HEAD~1:src/libxl/libxl_driver.c) v12.8.0=$(git rev-parse v12.8.0:src/libxl/libxl_driver.c) v10.5.0=$(git rev-parse v10.5.0:src/libxl/libxl_driver.c)"
for base in "master:$(git rev-parse HEAD~1)" "v12.8.0:v12.8.0" "v10.5.0:v10.5.0"; do
  name=${base%%:*}; ref=${base#*:}
  d=$W/wt-$name
  git worktree remove --force $d >/dev/null 2>&1 || true
  git worktree add -q --detach $d $ref
  cd $d
  echo "== $name  base=$(git rev-parse HEAD) tree=$(git rev-parse HEAD^{tree})"
  if git apply --check "$P"; then echo "git apply --check: OK"; else echo "git apply --check: FAIL"; fi
  if git apply --check --whitespace=error-all "$P"; then echo "git apply --check --whitespace=error-all: OK"; else echo "git apply --check --whitespace=error-all: FAIL"; fi
  out=$(patch -p1 --fuzz=0 --dry-run < "$P" 2>&1); rc=$?
  echo "patch -p1 --fuzz=0 --dry-run: rc=$rc :: $(echo "$out" | tr '\n' ' ')"
  # real application in a throw-away index: git am must succeed too
  git -c user.name=x -c user.email=x@x am -q "$P" && echo "git am: OK -> $(git log -1 --format='%H tree=%T')" || { echo "git am: FAIL"; git am --abort 2>/dev/null; }
  cd $W/src-libvirt
done
