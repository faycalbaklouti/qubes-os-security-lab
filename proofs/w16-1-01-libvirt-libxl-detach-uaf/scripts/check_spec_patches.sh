#!/bin/bash
# Usage: check_spec_patches.sh REPO_DIR LIBVIRT_VERSION LABEL
set -u
REPO=$1; V=$2; L=$3; W=<workdir>
export HOME=$W/home
spec=$REPO/libvirt.spec.in
mapfile -t LIST < <(grep -E '^Patch[0-9]+:' $spec | awk '{print $2}')
echo "[$L] repo head: $(git -C $REPO rev-parse HEAD) tree: $(git -C $REPO rev-parse HEAD^{tree})"
echo "[$L] spec lists ${#LIST[@]} patches; last: ${LIST[-1]}"
# parity: every listed file exists, every NNNN-*.patch file is listed, numbers are consecutive
rc=0
for p in "${LIST[@]}"; do [ -f $REPO/$p ] || { echo "[$L] MISSING FILE $p"; rc=1; }; done
for f in $(cd $REPO; ls [0-9][0-9][0-9][0-9]-*.patch); do printf '%s\n' "${LIST[@]}" | grep -qx "$f" || { echo "[$L] ORPHAN FILE (no PatchNNNN line) $f"; rc=1; }; done
n=0; for p in "${LIST[@]}"; do n=$((n+1)); pre=$(printf '%04d' $n); [[ $p == $pre-* ]] || { echo "[$L] numbering gap at $n: $p"; rc=1; }; done
for p in "${LIST[@]}"; do ln=$(grep -E "^Patch[0-9]+: $p\$" $spec | sed -E 's/^Patch([0-9]+):.*/\1/'); [[ ${p%%-*} == $ln ]] || { echo "[$L] PatchNNNN/file number mismatch: $ln vs $p"; rc=1; }; done
echo "[$L] spec/file parity rc=$rc"
# A) rpm %autosetup -S git_am equivalent (git am --reject) on the real tarball
T=$W/trees/spec-$L-gitam; rm -rf $T; mkdir -p $T; tar --no-same-owner -xf $W/dl/libvirt-$V.tar.xz -C $T --strip-components=1; cd $T
git init -q; git config user.name rpm-build; git config user.email "<rpm-build>"; git config gc.auto 0
git add --force .; git commit -q --allow-empty -a --author "rpm-build <rpm-build>" -m "libvirt-$V base"
am_fail=0; for p in "${LIST[@]}"; do git am --reject $REPO/$p >/tmp/am-$L.log 2>&1 || { echo "[$L] git am FAIL $p"; cat /tmp/am-$L.log; am_fail=1; break; }; done
echo "[$L] git am --reject: failures=$am_fail; head tree $(git rev-parse HEAD^{tree}); libxl_driver.c blob $(git rev-parse HEAD:src/libxl/libxl_driver.c)"
# B) plain patch -p1 --fuzz=0 on a second pristine extraction
T2=$W/trees/spec-$L-patch; rm -rf $T2; mkdir -p $T2; tar --no-same-owner -xf $W/dl/libvirt-$V.tar.xz -C $T2 --strip-components=1; cd $T2
p_fail=0; tot_off=0; tot_fuzz=0
for p in "${LIST[@]}"; do
  out=$(patch -p1 --fuzz=0 --no-backup-if-mismatch < $REPO/$p 2>&1); r=$?
  off=$(echo "$out" | grep -c 'offset'); fz=$(echo "$out" | grep -c -i 'fuzz'); tot_off=$((tot_off+off)); tot_fuzz=$((tot_fuzz+fz))
  if [ $r -ne 0 ] || [ $fz -ne 0 ]; then echo "[$L] patch FAIL $p rc=$r"; echo "$out"; p_fail=1; break; fi
done
echo "[$L] patch -p1 --fuzz=0: failures=$p_fail hunks-with-offset=$tot_off fuzz-lines=$tot_fuzz; rej/orig files: $(find . -name '*.rej' -o -name '*.orig' | wc -l)"
echo "[$L] libxl_driver.c identical between git-am tree and patch tree: $(cmp -s $T/src/libxl/libxl_driver.c $T2/src/libxl/libxl_driver.c && echo YES || echo NO)"

# C) the same series with patch -p1 --fuzz=0 on a git archive of the upstream tag
T3=$W/trees/spec-$L-tag; rm -rf $T3; mkdir -p $T3; git -C $W/src-libvirt archive v$V | tar -x -C $T3; cd $T3
t_fail=0; t_off=0; t_fuzz=0
for p in "${LIST[@]}"; do
  out=$(patch -p1 --fuzz=0 --no-backup-if-mismatch < $REPO/$p 2>&1); r=$?
  off=$(echo "$out" | grep -c 'offset'); fz=$(echo "$out" | grep -c -i 'fuzz'); t_off=$((t_off+off)); t_fuzz=$((t_fuzz+fz))
  if [ $r -ne 0 ] || [ $fz -ne 0 ]; then echo "[$L] patch on tag FAIL $p rc=$r"; echo "$out"; t_fail=1; break; fi
done
echo "[$L] patch -p1 --fuzz=0 on git tag v$V (commit $(git -C $W/src-libvirt rev-parse v$V^{commit})): failures=$t_fail hunks-with-offset=$t_off fuzz-lines=$t_fuzz; rej/orig files: $(find . -name '*.rej' -o -name '*.orig' | wc -l)"
echo "[$L] libxl_driver.c identical between tarball tree and tag tree: $(cmp -s $T2/src/libxl/libxl_driver.c $T3/src/libxl/libxl_driver.c && echo YES || echo NO)"
# D) the new patch alone: offsets and fuzz against the tree its predecessors produce
last=${LIST[-1]}
T4=$W/trees/spec-$L-last; rm -rf $T4; mkdir -p $T4; tar --no-same-owner -xf $W/dl/libvirt-$V.tar.xz -C $T4 --strip-components=1; cd $T4
for p in "${LIST[@]::${#LIST[@]}-1}"; do patch -p1 --fuzz=0 --no-backup-if-mismatch -s < $REPO/$p >/dev/null 2>&1 || { echo "[$L] predecessor $p failed"; break; }; done
echo "[$L] new patch $last alone: $(patch -p1 --fuzz=0 --dry-run < $REPO/$last 2>&1 | tr '\n' ' ')"
