#!/bin/bash
set -x
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq build-essential devscripts equivs git fakeroot >/dev/null
cd /b
for v in base head; do for d in trees/$v/*/; do r=$(basename $d); [ -d $d/debian ] || continue
  ( cd $d && mk-build-deps -i -r -t "apt-get -y -qq --no-install-recommends" debian/control >/dev/null 2>&1; rm -f *build-deps*;
    dpkg-buildpackage -b -us -uc -d > ../$r.build.log 2>&1; echo "$v $r rc=$?" )
done; done
ls -la trees/*/*.deb
