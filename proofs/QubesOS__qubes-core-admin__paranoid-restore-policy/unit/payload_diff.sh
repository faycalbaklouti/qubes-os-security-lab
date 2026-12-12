#!/bin/sh
# usage: payload_diff.sh stock.rpm new.rpm out.txt
set -e
S=$1; N=$2; OUT=$3
D=$(mktemp -d); mkdir $D/s $D/n
(cd $D/s && rpm2cpio $S | cpio -idm --quiet)
(cd $D/n && rpm2cpio $N | cpio -idm --quiet)
{
echo "stock: $(basename $S) sha256 $(sha256sum $S | cut -d' ' -f1)"
echo "new:   $(basename $N) sha256 $(sha256sum $N | cut -d' ' -f1)"
echo "== file list diff (rpm -qlp)"
diff <(rpm -qlp $S) <(rpm -qlp $N) && echo "(identical file lists)"
echo "== files whose content differs (pyc/__pycache__ excluded)"
diff -rq --no-dereference $D/s $D/n | grep -v __pycache__ | sed "s#$D/[sn]/##g" || true
echo "== unified diff of differing text files"
diff -ru --no-dereference $D/s $D/n -x __pycache__ | sed "s#$D/[sn]/##g" || true
echo "== __pycache__ differing count"
diff -rq --no-dereference $D/s $D/n | grep -c __pycache__ || true
echo "== scriptlets diff"
diff <(rpm -qp --scripts $S) <(rpm -qp --scripts $N) && echo "(identical scriptlets)"
echo "== requires diff"
diff <(rpm -qp --requires $S | sort) <(rpm -qp --requires $N | sort) && echo "(identical requires)"
} > $OUT 2>&1
rm -rf $D
D=$(mktemp -d); mkdir $D/s $D/n
(cd $D/s && rpm2cpio $S | cpio -idm --quiet)
(cd $D/n && rpm2cpio $N | cpio -idm --quiet)
{
echo "== qubesd-query.1.gz decompressed diff"
diff <(zcat $D/s/usr/share/man/man1/qubesd-query.1.gz) <(zcat $D/n/usr/share/man/man1/qubesd-query.1.gz) || true
echo "== __pycache__ files differing after skipping the 16-byte pyc header (mtime/size)"
c=0; for f in $(cd $D/s && find . -name '*.pyc'); do
  cmp -s <(tail -c +17 $D/s/$f) <(tail -c +17 $D/n/$f) || { echo "DIFF $f"; c=$((c+1)); }
done; echo "pyc bodies differing: $c"
} >> $OUT 2>&1
rm -rf $D
