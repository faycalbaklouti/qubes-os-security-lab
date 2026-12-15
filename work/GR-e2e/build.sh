#!/bin/bash
# usage: build.sh <tree> <target> <platform>
L=/srv/qubes-lab/runs/completion-20261212/GR-e2e
T=$1; TGT=$2; PLAT=$3
cd $L/$T || exit 1
if [ ! -f configure ]; then
  ./bootstrap --gnulib-srcdir=$L/gnulib --skip-po > $L/logs/bootstrap-$T.log 2>&1 || { echo bootstrap fail; exit 1; }
fi
B=$L/build/$T-$TGT-$PLAT
mkdir -p $B && cd $B
if [ ! -f Makefile ]; then
  $L/$T/configure --target=$TGT --with-platform=$PLAT --disable-werror --prefix=$B/inst > $L/logs/conf-$T-$TGT-$PLAT.log 2>&1 || { echo conf fail; exit 1; }
fi
nice make -j6 > $L/logs/make-$T-$TGT-$PLAT.log 2>&1 && make install >> $L/logs/make-$T-$TGT-$PLAT.log 2>&1 && echo OK $T $TGT $PLAT || echo FAIL $T $TGT $PLAT
