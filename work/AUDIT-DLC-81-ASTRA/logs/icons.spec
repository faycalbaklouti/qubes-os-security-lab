Name: menu-icon-check
Version: %{revision}
Release: 1
Summary: Temporary upgrade test for desktop icons
License: GPL
BuildArch: noarch
AutoReqProv: no

%description
Only the PNG payload, post and preun scriptlets from the indicated checkout.

%install
mkdir -p %{buildroot}/usr/share/qubes/icons
for icon in %{checkout}/icons/*.png; do
    gm convert -resize 48 "$icon" "%{buildroot}/usr/share/qubes/icons/${icon##*/}"
done

%post
set -x
%(awk '/^%%post$/{body=1;next} /^%%preun$/{exit} body' %{checkout}/rpm_spec/desktop-linux-common.spec.in)

%preun
%(awk '/^%%preun$/{body=1;next} /^%%files$/{exit} body' %{checkout}/rpm_spec/desktop-linux-common.spec.in)

%files
/usr/share/qubes/icons/*.png
