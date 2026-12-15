Name: qubes-template-u1bver-b
Version: 1.0
Release: 1
Summary: test template with symlink root.img
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%description
EXP-U1b-ver symlink test
%install
mkdir -p $RPM_BUILD_ROOT/var/lib/qubes/vm-templates/u1bver-b
ln -s /home/user/u1bver/canary-b $RPM_BUILD_ROOT/var/lib/qubes/vm-templates/u1bver-b/root.img
%files
/var/lib/qubes/vm-templates/u1bver-b
