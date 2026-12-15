#!/bin/sh
# Build a small template RPM with the same layout as qubes-builderv2's
# template.spec (split root.img tar, template.conf, appmenus lists).
set -eu
L=/srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/f01/legit
rm -rf "$L"; mkdir -p "$L/src" "$L/rpmbuild"
cd "$L/src"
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
rm root.img.tar
ls root.img.part.* | wc -l
printf 'xterm.desktop\n' > whitelisted-appmenus.list
printf 'xterm.desktop\n' > vm-whitelisted-appmenus.list
printf 'xterm.desktop\n' > netvm-whitelisted-appmenus.list
printf 'virt_mode=pvh\n' > template.conf
cd "$L"
cat > legit.spec <<EOF
Name: qubes-template-u1bver-legit
Version: 1.0
Release: 1
Summary: small template laid out like qubes-builderv2 template.spec
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%define dest_dir /var/lib/qubes/vm-templates/u1bver-legit
%description
EXP-U1b-ver regression template
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}/apps \$RPM_BUILD_ROOT/%{dest_dir}/apps.templates \$RPM_BUILD_ROOT/%{dest_dir}/apps.tempicons
cp $L/src/root.img.part.* $L/src/*.list $L/src/template.conf \$RPM_BUILD_ROOT/%{dest_dir}/
%files
%{dest_dir}
EOF
rpmbuild --define "_topdir $L/rpmbuild" -bb legit.spec > build.log 2>&1
rpm -qlvp rpmbuild/RPMS/noarch/*.rpm
sha256sum rpmbuild/RPMS/noarch/*.rpm
