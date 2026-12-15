#!/bin/bash
# runs inside the container: build-in.sh <dir> <name> <tag>
set -e
d=/build/$1; cd $d
echo "## $(date -u +%FT%TZ) building $2 ($3) in $(cat /etc/fedora-release)"
dnf -y -q builddep SPECS/$2.spec >/dev/null
rpmbuild -ba --define "_topdir $d" --define "dist .$3.fc44" SPECS/$2.spec > build.log 2>&1 || { tail -40 build.log; exit 1; }
ls RPMS/*/ SRPMS/
