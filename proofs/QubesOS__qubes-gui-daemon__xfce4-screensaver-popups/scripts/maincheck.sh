#!/bin/bash
# Compile check of qubes-gui-daemon main + the two PR commits (gui-daemon/ with -Wall -Wextra -Werror), headers from qubes-gui-common main
set -euo pipefail
W=/srv/qubes-lab/runs/IF9/guid-build/maincheck; rm -rf $W; mkdir -p $W
git -C /srv/qubes-lab/runs/IF9/work/qubes-gui-daemon archive --prefix=gd/ guid-xfce4-screensaver | tar xf - -C $W
git clone -q --depth 1 https://github.com/QubesOS/qubes-gui-common.git $W/gui-common
echo "gui-daemon head: $(git -C /srv/qubes-lab/runs/IF9/work/qubes-gui-daemon rev-parse guid-xfce4-screensaver)  gui-common main: $(git -C $W/gui-common rev-parse HEAD)"
cp /srv/qubes-lab/runs/IF9/guid-build/RPM-GPG-KEY-qubes-4.3-primary $W/
cat > $W/qubes.repo <<'EOF'
[qubes-host-r4.3]
name=Qubes OS R4.3 host (dom0) packages
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41
gpgcheck=1
gpgkey=file:///w/RPM-GPG-KEY-qubes-4.3-primary
enabled=1
EOF
nice -n 19 podman run --rm -v $W:/w:Z registry.fedoraproject.org/fedora:41 bash -c '
set -e
cp /w/qubes.repo /etc/yum.repos.d/
dnf -y -q install gcc make pkgconf-pkg-config libX11-devel libxcb-devel xcb-util-devel libXrandr-devel libconfig-devel libpng-devel libnotify-devel xen-devel qubes-db-devel qubes-core-libs-devel qubes-libvchan-xen-devel qubes-utils-devel qubes-gui-common-devel >/dev/null 2>&1
cp /w/gui-common/include/*.h /usr/include/ && echo "installed gui-common main headers: $(ls /w/gui-common/include/)"
cd /w/gd/gui-daemon && make BACKEND_VMM=xen qubes-guid 2>&1 | tail -5
ls -la qubes-guid && ./qubes-guid --help 2>&1 | grep screensaver-name'
