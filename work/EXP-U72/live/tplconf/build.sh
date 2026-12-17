#!/bin/bash
set -euo pipefail
exec > >(tee /fuzz/logs/tplconf-build.log) 2>&1
dnf5 -y -q install rpm-build >/dev/null 2>&1
T=/fuzz/tplconf
rm -rf "$T" && mkdir -p "$T"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
N=u72-confcheck
mkdir -p "$T/SOURCES/$N"
truncate -s 64M "$T/SOURCES/$N/root.img"
cat > "$T/SOURCES/$N/template.conf" <<'EOF'
gui=1
qrexec=1
linux-stubdom=0
net.fake-ip=10.137.0.250
net.fake-gateway=10.137.0.1
net.fake-netmask=255.255.255.255
virt-mode=pv
kernel=6.18.51-1.fc41
autostart=True
provides_network=True
template_for_dispvms=True
netvm=sys-net
default_dispvm=sys-firewall
qrexec_timeout=5
service.qubes-update-check=1
EOF
printf 'qubes-run-terminal.desktop\n' > "$T/SOURCES/$N/vm-whitelisted-appmenus.list"
printf 'qubes-run-terminal.desktop\n' > "$T/SOURCES/$N/whitelisted-appmenus.list"
printf 'qubes-run-terminal.desktop\n' > "$T/SOURCES/$N/netvm-whitelisted-appmenus.list"
cat > "$T/SPECS/$N.spec" <<EOF
Name: qubes-template-$N
Version: 4.3.0
Release: 1
Summary: EXP-U72 template.conf allow-list check (lab only, unsigned)
License: GPLv2+
BuildArch: noarch
%description
Lab-only test package: a 64 MiB empty root image and a template.conf that asks for privileged settings.
%install
mkdir -p %{buildroot}/var/lib/qubes/vm-templates/$N
cp -a %{_sourcedir}/$N/. %{buildroot}/var/lib/qubes/vm-templates/$N/
%files
/var/lib/qubes/vm-templates/$N
EOF
rpmbuild --define "_topdir $T" -bb "$T/SPECS/$N.spec" >/dev/null
f=$(ls "$T"/RPMS/noarch/*.rpm)
ls -la "$f"
rpm -qpl "$f"
cp "$f" /fuzz/serve/tplconf.rpm
sha256sum /fuzz/serve/tplconf.rpm
echo TPLCONF_BUILT
