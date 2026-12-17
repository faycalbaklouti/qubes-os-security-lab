#!/bin/bash
set -euo pipefail
dnf5 -y -q install python3 createrepo_c rpm-build rpm-libs rpm-sequoia >/dev/null 2>&1

cat > /etc/yum.repos.d/u72ver-extra.repo <<'REPO'
[updates-archive]
name=Fedora 41 updates archive
baseurl=https://fedoraproject-updates-archive.fedoraproject.org/fedora/41/x86_64/
enabled=1
gpgcheck=0
REPO

echo "=== TEST 1: Does dnf5 <public-ip> match Obsoletes: against virtual Provides:? ==="
mkdir -p /tmp/obtest/{SPECS,RPMS,SRPMS,BUILD,SOURCES,root,repo}
cat > /tmp/obtest/SPECS/foo.spec <<'SPEC'
Name: test-foo
Version: 1.0
Release: 1
Summary: test installed package
License: MIT
BuildArch: noarch
Provides: virtual-bar = 1.0-1
%description
test
%files
SPEC
cat > /tmp/obtest/SPECS/baz.spec <<'SPEC'
Name: test-baz
Version: 2.0
Release: 1
Summary: test obsoleter via Provides
License: MIT
BuildArch: noarch
Obsoletes: virtual-bar < 2.0
Provides: virtual-bar = 2.0-1
%description
test
%files
SPEC
cat > /tmp/obtest/SPECS/qux.spec <<'SPEC'
Name: test-qux
Version: 2.0
Release: 1
Summary: test obsoleter via Name
License: MIT
BuildArch: noarch
Obsoletes: test-foo < 2.0
%description
test
%files
SPEC
rpmbuild --define "_topdir /tmp/obtest" -bb /tmp/obtest/SPECS/foo.spec >/dev/null 2>&1
rpmbuild --define "_topdir /tmp/obtest" -bb /tmp/obtest/SPECS/baz.spec >/dev/null 2>&1
rpmbuild --define "_topdir /tmp/obtest" -bb /tmp/obtest/SPECS/qux.spec >/dev/null 2>&1

rpm --root=/tmp/obtest/root --initdb
rpm --root=/tmp/obtest/root -ivh --nodeps /tmp/obtest/RPMS/noarch/test-foo-1.0-1.noarch.rpm

mkdir -p /tmp/obtest/repo-prov /tmp/obtest/repo-name /tmp/obtest/root/etc/yum.repos.d
cp /tmp/obtest/RPMS/noarch/test-baz-2.0-1.noarch.rpm /tmp/obtest/repo-prov/
cp /tmp/obtest/RPMS/noarch/test-qux-2.0-1.noarch.rpm /tmp/obtest/repo-name/
createrepo_c -q /tmp/obtest/repo-prov
createrepo_c -q /tmp/obtest/repo-name

echo "--- 1a. Obsoletes matching ONLY virtual Provides: (test-baz -> virtual-bar < 2.0) ---"
set +e
dnf5 --installroot=/tmp/obtest/root --repofrompath=p,file:///tmp/obtest/repo-prov --repo=p \
    --setopt=obsoletes=1 --setopt=gpgcheck=0 upgrade --assumeno
echo "rc_prov=$?"

echo "--- 1b. Control: Obsoletes matching package Name (test-qux -> test-foo < 2.0) ---"
dnf5 --installroot=/tmp/obtest/root --repofrompath=n,file:///tmp/obtest/repo-name --repo=n \
    --setopt=obsoletes=1 --setopt=gpgcheck=0 upgrade --assumeno
echo "rc_name=$?"
set -e

echo ""
echo "=== TEST 2: Supplements on real dom0 rpmdb (with ALL deps of xdg-desktop-portal-gtk + real upgrade highway) ==="
rm -rf /tmp/dom0root /tmp/supprepo
cp -a /w/dom0root /tmp/dom0root
mkdir -p /tmp/dom0root/var/lib/qubes/updates/rpm /tmp/dom0root/var/cache/libdnf5 /tmp/dom0root/var/lib/dnf /tmp/dom0root/var/log /tmp/dom0root/var/lib /tmp/supprepo
ln -sfn ../../usr/lib/sysimage/rpm /tmp/dom0root/var/lib/rpm

dnf5 -q download --releasever=41 --repo=fedora --repo=updates --arch=x86_64 --arch=noarch --destdir=/tmp/supprepo \
    xdg-desktop-portal-gtk xdg-desktop-portal ModemManager-glib fuse-common fuse3 geoclue2 low-memory-monitor
dnf5 -q download --releasever=41 --repo=updates-testing --arch=x86_64 --destdir=/tmp/supprepo highway
ls -la /tmp/supprepo/
cp /tmp/supprepo/*.rpm /tmp/dom0root/var/lib/qubes/updates/rpm/
createrepo_c -q /tmp/dom0root/var/lib/qubes/updates

set +e
echo "--- 2a. highway upgrade + xdg-desktop-portal-gtk (+ all deps), default dom0 config (autodetect=1) ---"
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
    --setopt=exclude_from_weak_autodetect=1 \
    --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
    upgrade --exclude='qubes-template-*' --assumeno
echo "rc_2a=$?"

echo "--- 2b. same with exclude_from_weak_autodetect=0 ---"
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
    --setopt=exclude_from_weak_autodetect=0 \
    --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
    upgrade --exclude='qubes-template-*' --assumeno
echo "rc_2b=$?"
set -e

echo ""
echo "=== TEST 3: Synthetic Supplements when supplemented package IS upgraded (with autodetect=1 vs autodetect=0) ==="
mkdir -p /tmp/suptest/{SPECS,RPMS,SRPMS,BUILD,SOURCES,root,repo}
cat > /tmp/suptest/SPECS/base1.spec <<'SPEC'
Name: test-base
Version: 1.0
Release: 1
Summary: base v1
License: MIT
BuildArch: noarch
%description
base v1
%files
SPEC
cat > /tmp/suptest/SPECS/base2.spec <<'SPEC'
Name: test-base
Version: 2.0
Release: 1
Summary: base v2
License: MIT
BuildArch: noarch
%description
base v2
%files
SPEC
cat > /tmp/suptest/SPECS/addon.spec <<'SPEC'
Name: test-addon
Version: 1.0
Release: 1
Summary: addon supplementing test-base
License: MIT
BuildArch: noarch
Supplements: test-base
%description
addon
%files
SPEC
cat > /tmp/suptest/SPECS/other1.spec <<'SPEC'
Name: test-other
Version: 1.0
Release: 1
Summary: other v1
License: MIT
BuildArch: noarch
%description
other v1
%files
SPEC
cat > /tmp/suptest/SPECS/other2.spec <<'SPEC'
Name: test-other
Version: 2.0
Release: 1
Summary: other v2
License: MIT
BuildArch: noarch
%description
other v2
%files
SPEC
for sp in base1 base2 addon other1 other2; do
    rpmbuild --define "_topdir /tmp/suptest" -bb "/tmp/suptest/SPECS/$sp.spec" >/dev/null 2>&1
done
rpm --root=/tmp/suptest/root --initdb
rpm --root=/tmp/suptest/root -ivh --nodeps /tmp/suptest/RPMS/noarch/test-base-1.0-1.noarch.rpm /tmp/suptest/RPMS/noarch/test-other-1.0-1.noarch.rpm

mkdir -p /tmp/suptest/repo-same /tmp/suptest/repo-other /tmp/suptest/repo-alone
cp /tmp/suptest/RPMS/noarch/test-base-2.0-1.noarch.rpm /tmp/suptest/RPMS/noarch/test-addon-1.0-1.noarch.rpm /tmp/suptest/repo-same/
cp /tmp/suptest/RPMS/noarch/test-other-2.0-1.noarch.rpm /tmp/suptest/RPMS/noarch/test-addon-1.0-1.noarch.rpm /tmp/suptest/repo-other/
cp /tmp/suptest/RPMS/noarch/test-addon-1.0-1.noarch.rpm /tmp/suptest/repo-alone/
createrepo_c -q /tmp/suptest/repo-same
createrepo_c -q /tmp/suptest/repo-other
createrepo_c -q /tmp/suptest/repo-alone

set +e
echo "--- 3a. test-addon ALONE (Supplements: test-base, autodetect=1) ---"
dnf5 --installroot=/tmp/suptest/root --repofrompath=r,file:///tmp/suptest/repo-alone --repo=r \
    --setopt=gpgcheck=0 --setopt=install_weak_deps=1 --setopt=exclude_from_weak_autodetect=1 upgrade --assumeno
echo "rc_3a=$?"

echo "--- 3b. test-other upgraded + test-addon (Supplements: test-base, autodetect=1) ---"
dnf5 --installroot=/tmp/suptest/root --repofrompath=r,file:///tmp/suptest/repo-other --repo=r \
    --setopt=gpgcheck=0 --setopt=install_weak_deps=1 --setopt=exclude_from_weak_autodetect=1 upgrade --assumeno
echo "rc_3b=$?"

echo "--- 3c. test-base ITSELF upgraded + test-addon (Supplements: test-base, autodetect=1) ---"
dnf5 --installroot=/tmp/suptest/root --repofrompath=r,file:///tmp/suptest/repo-same --repo=r \
    --setopt=gpgcheck=0 --setopt=install_weak_deps=1 --setopt=exclude_from_weak_autodetect=1 upgrade --assumeno
echo "rc_3c=$?"
set -e
