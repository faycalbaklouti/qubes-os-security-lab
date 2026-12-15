#!/bin/sh
# r44-audit: build the #546 test template RPMs (same payloads as the U1b-ver proof, lane names):
# test-546a (root.img.part.00 -> canary-a symlink), test-546b (root.img -> canary-b symlink),
# test-546legit (split root.img tar, template.conf, appmenus lists, like qubes-builderv2's template.spec).
set -eu
L=/out
mkdir -p "$L/rpmbuild" "$L/legit-src"
cd "$L"
for c in a b; do
  if [ "$c" = a ]; then link=root.img.part.00; tgt=/home/user/test-546/canary-a; else link=root.img; tgt=/home/user/test-546/canary-b; fi
  cat > "test-546$c.spec" <<EOF
Name: qubes-template-test-546$c
Version: 1.0
Release: 1
Summary: test template with symlink $link
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%description
r44-audit regression run of qubes-core-admin-client#546 (symlink case $c)
%install
mkdir -p \$RPM_BUILD_ROOT/var/lib/qubes/vm-templates/test-546$c
ln -s $tgt \$RPM_BUILD_ROOT/var/lib/qubes/vm-templates/test-546$c/$link
%files
/var/lib/qubes/vm-templates/test-546$c
EOF
  rpmbuild --define "_topdir $L/rpmbuild" -bb "test-546$c.spec" > "build-$c.log" 2>&1
done
cd "$L/legit-src"
python3 - <<'PY'
import hashlib
data = bytearray(16 * 1024 * 1024)
for off in range(0, len(data), 1024 * 1024):
    tag = f'U1BVER-LEGIT-ROOT-IMG offset {off}\n'.encode()
    data[off:off + len(tag)] = tag
open('root.img', 'wb').write(data)
print('root.img sha256', hashlib.sha256(data).hexdigest())
PY
tar cSf root.img.tar root.img
split -d -b 1M root.img.tar root.img.part.
rm root.img.tar root.img
printf 'xterm.desktop\n' > whitelisted-appmenus.list
printf 'xterm.desktop\n' > vm-whitelisted-appmenus.list
printf 'xterm.desktop\n' > netvm-whitelisted-appmenus.list
printf 'virt_mode=pvh\n' > template.conf
cd "$L"
cat > legit.spec <<EOF
Name: qubes-template-test-546legit
Version: 1.0
Release: 1
Summary: small template laid out like qubes-builderv2 template.spec
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%define dest_dir /var/lib/qubes/vm-templates/test-546legit
%description
r44-audit regression template for qubes-core-admin-client#546
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}/apps \$RPM_BUILD_ROOT/%{dest_dir}/apps.templates \$RPM_BUILD_ROOT/%{dest_dir}/apps.tempicons
cp $L/legit-src/root.img.part.* $L/legit-src/*.list $L/legit-src/template.conf \$RPM_BUILD_ROOT/%{dest_dir}/
%files
%{dest_dir}
EOF
rpmbuild --define "_topdir $L/rpmbuild" -bb legit.spec > build-legit.log 2>&1
cd "$L/rpmbuild/RPMS/noarch"
for f in *.rpm; do echo "== $f"; rpm -qlvp "$f" | grep -vE '^drwx'; done
sha256sum *.rpm | tee "$L/rpm-sha256.txt"
