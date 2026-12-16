#!/bin/bash
# RESUBMIT-V3-core-admin: compare the built package with the signed stock one (files, scriptlets, requirements)
set -u
P=/b/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-4.rv3ca.fc41.noarch.rpm; S=/b/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
mkdir -p /tmp/p /tmp/s; (cd /tmp/p && rpm2cpio $P | cpio -idm --quiet); (cd /tmp/s && rpm2cpio $S | cpio -idm --quiet)
echo "== files that differ (without __pycache__):"; diff -rq --no-dereference /tmp/s /tmp/p | grep -v __pycache__ | sed 's#/tmp/[sp]##g'
echo "== __pycache__ files that differ: $(diff -rq --no-dereference /tmp/s /tmp/p | grep -c __pycache__)"
echo "== file lists:"; diff <(rpm -qlp $S | grep -v __pycache__) <(rpm -qlp $P | grep -v __pycache__) && echo IDENTICAL
echo "== scriptlets:"; diff <(rpm -qp --scripts $S) <(rpm -qp --scripts $P) && echo IDENTICAL
echo "== requires:"; diff <(rpm -qp --requires $S | sort) <(rpm -qp --requires $P | sort) && echo IDENTICAL
echo "== provides:"; diff <(rpm -qp --provides $S | sort) <(rpm -qp --provides $P | sort)
echo "== internal.py diff:"; diff -u /tmp/s/usr/lib/python3.13/site-packages/qubes/api/internal.py /tmp/p/usr/lib/python3.13/site-packages/qubes/api/internal.py
