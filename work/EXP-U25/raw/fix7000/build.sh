#!/bin/bash
# runs inside fedora:41 (podman, aws4): stock and patched qubes-core-dom0-linux from tag v4.3.26
set -euxo pipefail
rpm --import /b/qubes-release-4.3-signing-key.asc
cat > /etc/yum.repos.d/qubes-dom0-r4.3.repo <<'EOF'
[qubes-dom0-r4.3-current]
name=Qubes OS R4.3 dom0 (current)
baseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41
gpgcheck=1
gpgkey=file:///b/qubes-release-4.3-signing-key.asc
EOF
dnf -y -q install rpm-build git make pandoc gcc systemd-rpm-macros python3-devel python3-setuptools qubes-utils-devel >/b/deps.log 2>&1
rpm -q qubes-utils-devel
git config --global --add safe.directory '*'
for v in stock patched; do
  rm -rf /w/$v /w/wt-$v && mkdir -p /w/$v/{SOURCES,SPECS}
  git clone -q /b/src /w/wt-$v && git -C /w/wt-$v checkout -q v4.3.26
  if [ $v = patched ]; then git -C /w/wt-$v -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com am -q /b/0001-*.patch; fi
  git -C /w/wt-$v log -2 --format='%H %s'
  ver=$(cat /w/wt-$v/version); rel=1; [ $v = patched ] && rel=1.1.u25
  sed -e "s/@VERSION@/$ver/" -e "s/^Release:.*/Release:\t$rel%{?dist}/" /w/wt-$v/rpm_spec/core-dom0-linux.spec.in > /w/$v/SPECS/core-dom0-linux.spec
  git -C /w/wt-$v archive --prefix=qubes-core-dom0-linux-$ver/ -o /w/$v/SOURCES/qubes-core-dom0-linux-$ver.tar.gz HEAD
  rpmbuild -bb --define "_topdir /w/$v" --define "dist .fc41" /w/$v/SPECS/core-dom0-linux.spec > /b/rpmbuild-$v.log 2>&1
  mkdir -p /b/out/$v && cp /w/$v/RPMS/*/*.rpm /b/out/$v/
done
sha256sum /b/out/*/*.rpm
for v in stock patched; do rpm2cpio /b/out/$v/qubes-core-dom0-linux-4*.rpm | cpio -i --quiet --to-stdout ./usr/lib/udev/rules.d/00-qubes-ignore-devices.rules > /b/out/$v-00-rules; done
diff -u /b/out/stock-00-rules /b/out/patched-00-rules || true
