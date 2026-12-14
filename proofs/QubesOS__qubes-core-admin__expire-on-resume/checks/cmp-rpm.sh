#!/bin/bash
# EXP-U27-ver: payload of my built qubes-core-dom0 package against the signed stock package
set -u
B=/srv/qubes-lab/runs/EXP-U27-ver/build; IMG=localhost/track-c-8481-f41:latest
rm -rf $B/cmp; mkdir -p $B/cmp
cp $B/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm $B/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm $B/cmp/
cat > $B/cmp/in.sh <<'EOS'
cd /c
S=qubes-core-dom0-4.3.53-1.fc41; P=qubes-core-dom0-4.3.53-3.u27v.fc41
for d in $S $P; do mkdir -p $d; (cd $d && rpm2cpio ../$d.noarch.rpm | cpio -idm --quiet 2>/dev/null); done
echo "files: stock $(find $S -type f | wc -l), built $(find $P -type f | wc -l)"
echo "--- differing files (without .pyc):"
diff -rq $S $P | grep -v -e "\.pyc differ"
echo "--- .pyc files that differ: $(diff -rq $S $P | grep -c "\.pyc differ")"
echo "--- diff of qubes/api/internal.py:"
diff -u $S/usr/lib/python3.13/site-packages/qubes/api/internal.py $P/usr/lib/python3.13/site-packages/qubes/api/internal.py
sha256sum $S/usr/lib/python3.13/site-packages/qubes/api/internal.py $P/usr/lib/python3.13/site-packages/qubes/api/internal.py $S/usr/lib/python3.13/site-packages/qubes/firewall.py $P/usr/lib/python3.13/site-packages/qubes/firewall.py
rpm -qp --scripts $S.noarch.rpm > s1.txt 2>/dev/null; rpm -qp --scripts $P.noarch.rpm > s2.txt 2>/dev/null; cmp s1.txt s2.txt && echo SCRIPTLETS_IDENTICAL
rpm -qp --requires $S.noarch.rpm 2>/dev/null | sort > r1.txt; rpm -qp --requires $P.noarch.rpm 2>/dev/null | sort > r2.txt; diff r1.txt r2.txt && echo REQUIRES_IDENTICAL
rm -rf $S $P s1.txt s2.txt r1.txt r2.txt
EOS
podman run --rm --network none -v $B/cmp:/c $IMG bash /c/in.sh
rm -rf $B/cmp
