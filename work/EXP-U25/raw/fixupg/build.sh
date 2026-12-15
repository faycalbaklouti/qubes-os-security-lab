#!/bin/bash
# runs inside fedora:41 (podman, aws4): stock and patched qubes-dist-upgrade from tag v4.2.5
set -euxo pipefail
dnf -y -q install rpm-build git python3 shellcheck >/b/deps.log 2>&1 || dnf -y -q install rpm-build git python3 >/b/deps.log 2>&1
git config --global --add safe.directory '*'
for v in stock patched; do
  rm -rf /w/$v /w/wt-$v && mkdir -p /w/$v/{SOURCES,SPECS}
  git clone -q /b/src /w/wt-$v && git -C /w/wt-$v checkout -q v4.2.5
  if [ $v = patched ]; then git -C /w/wt-$v -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com am -q /b/0001-*.patch; fi
  git -C /w/wt-$v log -2 --format='%H %s'
  bash -n /w/wt-$v/scripts/qubes-dist-upgrade-r4.3.sh && echo "bash -n ok ($v)"
  if command -v shellcheck >/dev/null; then shellcheck -S warning /w/wt-$v/scripts/qubes-dist-upgrade-r4.3.sh > /b/shellcheck-$v.txt 2>&1 || true; wc -l /b/shellcheck-$v.txt; fi
  ver=$(cat /w/wt-$v/version); rel=1; [ $v = patched ] && rel=1.1.u25
  sed -e "s/@VERSION@/$ver/" -e "s/^Release:.*/Release:\t$rel%{?dist}/" /w/wt-$v/qubes-dist-upgrade.spec.in > /w/$v/SPECS/qubes-dist-upgrade.spec
  git -C /w/wt-$v archive --prefix=qubes-dist-upgrade-$ver/ -o /w/$v/SOURCES/qubes-dist-upgrade-$ver.tar.gz HEAD
  rpmbuild -bb --define "_topdir /w/$v" --define "dist .fc41" /w/$v/SPECS/qubes-dist-upgrade.spec > /b/rpmbuild-$v.log 2>&1
  mkdir -p /b/out/$v && cp /w/$v/RPMS/noarch/*.rpm /b/out/$v/
done
sha256sum /b/out/*/*.rpm
diff /b/shellcheck-stock.txt /b/shellcheck-patched.txt && echo "shellcheck: no new warnings" || true
