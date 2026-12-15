set -e
cat > /etc/yum.repos.d/qubes.repo <<R
[qubes-host]
name=qubes r4.3 host
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41
gpgcheck=0
[qubes-host-t]
name=qubes r4.3 host testing
baseurl=https://yum.qubes-os.org/r4.3/current-testing/host/fc41
gpgcheck=0
R
dnf -y -q install gcc make pkgconf-pkg-config libX11-devel libxcb-devel xcb-util-devel libpng-devel libnotify-devel libconfig-devel glib2-devel qubes-libvchan-xen-devel qubes-utils-devel qubes-gui-common-devel qubes-db-devel xen-devel >/dev/null 2>&1 || dnf -y install qubes-libvchan-xen-devel qubes-utils-devel qubes-gui-common-devel 2>&1 | tail -5
rpm -q qubes-gui-common-devel qubes-libvchan-xen-devel qubes-utils-devel
cp /w/gc-include/*.h /usr/include/; cd /w/src/gui-daemon && make BACKEND_VMM=xen qubes-guid 2>&1 | tail -5
ls -la qubes-guid; sha256sum qubes-guid
