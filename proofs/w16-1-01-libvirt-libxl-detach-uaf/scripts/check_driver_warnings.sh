#!/bin/bash
# Usage: check_driver_warnings.sh  -> compiles the real libxl_driver.c (unpatched and patched) of both trees
set -u
W=<workdir>; export HOME=$W/home
for pair in "main:lv-12.8.0-main:main-asan" "r43:lv-10.5.0-r43:r43-asan"; do
  IFS=: read LABEL TREE BDIR <<< "$pair"
  B=$W/build/$BDIR
  mapfile -t FLAGS < $W/harness/out/$LABEL-after/cflags.txt
  for variant in before after; do
    if [ $variant = before ]; then SRC=$W/trees/$TREE/src/libxl/libxl_driver.c; else SRC=$W/trees/$TREE-fix/src/libxl/libxl_driver.c; fi
    REL=$(realpath --relative-to=$B $SRC)
    ( cd $B && cc "${FLAGS[@]}" -Werror -o /dev/null -c $REL ) > $W/logs/warn-$LABEL-$variant-werror.log 2>&1; rc=$?
    ( cd $B && cc "${FLAGS[@]}" -Wextra -Wno-error -o /dev/null -c $REL ) > $W/logs/warn-$LABEL-$variant-wextra.log 2>&1
    echo "[$LABEL/$variant] libvirt flags + -Werror: rc=$rc, warnings: $(grep -c 'warning:' $W/logs/warn-$LABEL-$variant-werror.log); with -Wextra: $(grep -c 'warning:' $W/logs/warn-$LABEL-$variant-wextra.log) warnings"
  done
done
