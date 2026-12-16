Name: u30-marker
Version: 1.0
Release: 1
Summary: forum-guides benign marker package (unsigned, built outside dom0)
License: Public Domain
BuildArch: noarch
%description
Benign test package for lane forum-guides. It shows that dom0 installs a local RPM file
without a signature and runs its scriptlet as root. It only writes a marker file.
%install
mkdir -p %{buildroot}/usr/share/u30-marker
echo "forum-guides marker" > %{buildroot}/usr/share/u30-marker/README
%post
echo "scriptlet ran as uid $(id -u) at $(date -u +%%FT%%TZ)" > /var/tmp/u30-marker-scriptlet-ran
%postun
rm -f /var/tmp/u30-marker-scriptlet-ran
%files
/usr/share/u30-marker/README
