#!/bin/sh
# Build two harmless test template RPMs whose payload holds a symlink to a
# canary file in dom0 user's home (case A: root.img.part.00, case B: root.img).
set -eu
L=/srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/f01
mkdir -p "$L/rpmbuild"
cd "$L"
for c in a b; do
  if [ "$c" = a ]; then link=root.img.part.00; tgt=/home/user/u1bver/canary-a; else link=root.img; tgt=/home/user/u1bver/canary-b; fi
  cat > "u1bver-$c.spec" <<EOF
Name: qubes-template-u1bver-$c
Version: 1.0
Release: 1
Summary: test template with symlink $link
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%description
EXP-U1b-ver symlink test
%install
mkdir -p \$RPM_BUILD_ROOT/var/lib/qubes/vm-templates/u1bver-$c
ln -s $tgt \$RPM_BUILD_ROOT/var/lib/qubes/vm-templates/u1bver-$c/$link
%files
/var/lib/qubes/vm-templates/u1bver-$c
EOF
  rpmbuild --define "_topdir $L/rpmbuild" -bb "u1bver-$c.spec" >"build-$c.log" 2>&1
done
find "$L/rpmbuild/RPMS" -name '*.rpm' -exec sha256sum {} +
for f in "$L"/rpmbuild/RPMS/noarch/*.rpm; do rpm -qlvp "$f"; done
