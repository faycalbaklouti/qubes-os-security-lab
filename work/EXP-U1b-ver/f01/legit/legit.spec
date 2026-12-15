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
mkdir -p $RPM_BUILD_ROOT/%{dest_dir}/apps $RPM_BUILD_ROOT/%{dest_dir}/apps.templates $RPM_BUILD_ROOT/%{dest_dir}/apps.tempicons
cp /srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/f01/legit/src/root.img.part.* /srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/f01/legit/src/*.list /srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/f01/legit/src/template.conf $RPM_BUILD_ROOT/%{dest_dir}/
%files
%{dest_dir}
