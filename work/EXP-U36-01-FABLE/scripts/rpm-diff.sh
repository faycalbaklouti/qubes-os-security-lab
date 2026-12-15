#!/bin/bash
set -eu
W=/srv/lanes/EXP-U36-01-FABLE/work
a=$(mktemp -d); b=$(mktemp -d)
(cd $a && rpm2cpio $W/rpms/main/qubes-core-dom0-4.4.1-1.main.fc41.noarch.rpm | cpio -idm --quiet 2>/dev/null)
(cd $b && rpm2cpio $W/rpms/fix/qubes-core-dom0-4.4.1-1.fix.fc41.noarch.rpm | cpio -idm --quiet 2>/dev/null)
echo "files in main package: $(find $a -type f | wc -l), in fix package: $(find $b -type f | wc -l)"
echo "files that differ (outside __pycache__):"
diff -rq $a $b | grep -v __pycache__ | sed "s|$a|main|g; s|$b|fix|g" || true
P=usr/lib/python3.13/site-packages
for f in qubes/vm/appvm.py qubes/vm/dispvm.py qubes/tests/vm/appvm.py qubes/events.py qubes/vm/qubesvm.py; do
  echo "$f main=$(sha256sum $a/$P/$f | cut -c1-16) fix=$(sha256sum $b/$P/$f | cut -c1-16) tree-main=$(git -C $W/qubes-core-admin show a9419362d5b9:$f | sha256sum | cut -c1-16) tree-fix=$(git -C $W/qubes-core-admin show fix/active-template-pre-set:$f | sha256sum | cut -c1-16)"
done
rm -rf $a $b
