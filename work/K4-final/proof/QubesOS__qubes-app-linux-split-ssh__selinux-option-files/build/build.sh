#!/bin/bash
# Runs inside fedora:44 with /lane = K4-final. Builds qubes-split-ssh (stock main and main+fix) with the repo own spec.
set -eux
dnf -y -q install rpm-build make git ShellCheck >/dev/null
git config --global --add safe.directory "*"
cd /lane/src/split-ssh
for rev in b7082e9c22cffe763833c6125bdcd1c89332e749:1.k4.main HEAD:1.k4.fix; do
  ref=${rev%%:*}; rel=${rev##*:}
  W=/work/$rel; mkdir -p $W
  name=qubes-split-ssh; ver=$(git show $ref:version)
  git archive --prefix=$name-$ver/ -o $W/$name-$ver.tar.gz $ref
  git show $ref:rpm_spec/split-ssh.spec.in | sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" -e "s/^Release:.*/Release:\t$rel%{dist}/" > $W/s.spec
  rpmbuild -bb --define "_sourcedir $W" --define "_rpmdir /lane/rpms" $W/s.spec > /lane/rpms/build-$rel.log 2>&1
done
shellcheck --version | head -2
git show b7082e9:src/start-agent > /tmp/sa-main; echo "shellcheck main:"; shellcheck /tmp/sa-main && echo clean
echo "shellcheck fix:"; shellcheck src/start-agent && echo clean
