#!/bin/bash
set -euo pipefail
dnf -q -y install rpm-build gcc make git python3-devel python3-setuptools systemd-rpm-macros ShellCheck pandoc cpio >/dev/null 2>&1
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
printf '[q]\nname=q\nbaseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41/\nenabled=1\ngpgcheck=1\ngpgkey=file:///work/keys/qubes-release-4.3-signing-key.asc\n' > /etc/yum.repos.d/q.repo
dnf -q -y install qubes-utils-devel >/dev/null 2>&1
rpm -q qubes-utils-devel
git config --global --add safe.directory '*'
build() {  # <srcdir> <ref> <spec.in> <name> <release> <outdir>
  local src=$1 ref=$2 specin=$3 name=$4 rel=$5 out=$6 t ver
  ver=$(git -C $src show $ref:version)
  t=$(mktemp -d); mkdir -p $t/rpmbuild/SOURCES $t/rpmbuild/SPECS
  git -C $src archive --format=tar --prefix="$name-$ver/" $ref | gzip -n > "$t/rpmbuild/SOURCES/$name-$ver.tar.gz"
  git -C $src show $ref:$specin | sed "s/@VERSION@/$ver/g; s/^Release:.*/Release:\t$rel%{?dist}/" > $t/rpmbuild/SPECS/x.spec
  rpmbuild --define "_topdir $t/rpmbuild" -bb $t/rpmbuild/SPECS/x.spec > /work/logs/rpmbuild-$name-$rel.log 2>&1 || { tail -30 /work/logs/rpmbuild-$name-$rel.log; exit 1; }
  mkdir -p $out; find $t/rpmbuild/RPMS -name "$name-[0-9]*.rpm" -exec cp {} $out/ \;
  rm -rf $t
}
build /work/work/dist-upgrade 2e5077735aaba6dd9bdceba331f6406ff14805f5 qubes-dist-upgrade.spec.in qubes-dist-upgrade 1.0.u25ver.stock /work/build/rebuilt-stock
build /work/work/dist-upgrade fix/lvm-devices-file qubes-dist-upgrade.spec.in qubes-dist-upgrade 1.1.u25ver /work/build/patched
build /work/work/admin-linux fix/7000-detached-loop rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux 1.1.u25ver /work/build/patched
cd /work/work/dist-upgrade
git show 2e5077735aaba6dd9bdceba331f6406ff14805f5:scripts/qubes-dist-upgrade-r4.3.sh > /tmp/stock.sh
git show fix/lvm-devices-file:scripts/qubes-dist-upgrade-r4.3.sh > /tmp/patched.sh
(shellcheck -S warning /tmp/stock.sh | grep -c 'SC[0-9]' || true) > /work/logs/shellcheck-count-stock.txt
(shellcheck -S warning /tmp/patched.sh | grep -c 'SC[0-9]' || true) > /work/logs/shellcheck-count-patched.txt
L1=$(grep -n '^r42_lvm_filter=' /tmp/patched.sh | cut -d: -f1); L2=$(grep -n '^import_lvm_devices() {' /tmp/patched.sh | cut -d: -f1)
shellcheck -S style -f gcc /tmp/patched.sh | awk -F: -v a=$L1 -v b=$L2 '($2>=a && $2<=a+1) || ($2>=b && $2<=b+11)' > /work/logs/shellcheck-new-lines.txt || true
[ -s /work/logs/shellcheck-new-lines.txt ] || echo "shellcheck (style level) reports nothing on the new lines" > /work/logs/shellcheck-new-lines.txt
chown -R 1000:1000 /work/build /work/logs 2>/dev/null || true
