#!/bin/sh
# usage: rpmbuild.sh <repo dir> <spec.in> ; builds from git HEAD of the repo
set -ex
repo=/w/$1; specin=$2
cd $repo
git config --global --add safe.directory $repo
name=$(sed -n "s/^Name:[[:space:]]*//p" rpm_spec/$specin)
ver=$(cat version)
top=/root/rpmbuild; mkdir -p $top/SOURCES $top/SPECS
git archive --prefix=$name-$ver/ -o $top/SOURCES/$name-$ver.tar.gz HEAD
sed -e "s/@VERSION@/$ver/" -e "s/@BACKEND_VMM@/xen/" -e "s/@CHANGELOG@//" \
    -e "s/^\(Release:[[:space:]]*\)1%/\11.fix8481%/" \
    rpm_spec/$specin > $top/SPECS/$name.spec
grep -E "^(Name|Version|Release):" $top/SPECS/$name.spec
cp /w/ci/qubes-dom0.repo /etc/yum.repos.d/; dnf builddep -y $top/SPECS/$name.spec > /w/build/v4353-builddep-$name.log 2>&1
rpmbuild -ba --define "dist .fc41" $top/SPECS/$name.spec > /w/build/v4353-rpmbuild-$name.log 2>&1
cp $top/RPMS/*/*.rpm $top/SRPMS/*.rpm /w/rpms-v4353/
