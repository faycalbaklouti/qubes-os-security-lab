#!/bin/bash
set -euo pipefail
dnf5 -y -q install python3 createrepo_c rpm-libs rpm-sequoia cpio python3-libdnf5 >/dev/null 2>&1

cat > /etc/yum.repos.d/u72ver-extra.repo <<'REPO'
[updates-archive]
name=Fedora 41 updates archive
baseurl=https://fedoraproject-updates-archive.fedoraproject.org/fedora/41/x86_64/
enabled=1
gpgcheck=0

[q43-current]
name=q43-current
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41/
enabled=1
gpgcheck=0

[q43-current-testing]
name=q43-current-testing
baseurl=https://yum.qubes-os.org/r4.3/current-testing/host/fc41/
enabled=1
gpgcheck=0

[q43-security-testing]
name=q43-security-testing
baseurl=https://yum.qubes-os.org/r4.3/security-testing/host/fc41/
enabled=1
gpgcheck=0

[q43-unstable]
name=q43-unstable
baseurl=https://yum.qubes-os.org/r4.3/unstable/host/fc41/
enabled=1
gpgcheck=0
REPO

python3 /w/scripts/inspect_meta.py | tee /w/logs/meta_hits_summary.txt

echo "=== SETTING UP READ-ONLY COPY OF STOCK DOM0 INSTALLROOT ==="
rm -rf /tmp/dom0root
cp -a /w/dom0root /tmp/dom0root
mkdir -p /tmp/dom0root/var/lib/qubes/updates/rpm /tmp/dom0root/var/cache/libdnf5 /tmp/dom0root/var/lib/dnf /tmp/dom0root/etc/yum.repos.d /tmp/dom0root/var/log
mkdir -p /tmp/dom0root/var/lib
ln -sfn ../../usr/lib/sysimage/rpm /tmp/dom0root/var/lib/rpm

echo "=== DOWNLOADING SHIPPED RPMCANON & TEST CANDIDATES ==="
mkdir -p /tmp/dl /tmp/keydb
dnf5 -q download --releasever=41 --repo=q43-current --arch=x86_64 --destdir=/tmp/dl qubes-rpm-oxide >/dev/null 2>&1
(cd /tmp/dl && rpm2cpio qubes-rpm-oxide-*.x86_64.rpm | cpio -idm ./usr/bin/rpmcanon 2>/dev/null)
RPMCANON=/tmp/dl/usr/bin/rpmcanon
rpmkeys --dbpath=/tmp/keydb --import /tmp/dom0root/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /tmp/dom0root/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary

test_repo_case() {
    local label="$1"
    shift
    echo ""
    echo "============================================================"
    echo "CASE: $label"
    echo "============================================================"
    rm -rf /tmp/dom0root/var/lib/qubes/updates/rpm/* /tmp/dom0root/var/lib/qubes/updates/repodata
    for rpmf in "$@"; do
        bn=$(basename "$rpmf")
        echo "  verifying $bn with shipped rpmcanon + rpmkeys (primary Fedora 41 + Qubes 4.3 keys only)..."
        "$RPMCANON" --allow-old-pkgs --dbpath=/tmp/keydb -- "$rpmf" "/tmp/dom0root/var/lib/qubes/updates/rpm/$bn"
        rpmkeys --dbpath=/tmp/keydb -K --define='_pkgverify_level all' --define='_pkgverify_flags 0x0' -- "/tmp/dom0root/var/lib/qubes/updates/rpm/$bn"
    done
    createrepo_c -q /tmp/dom0root/var/lib/qubes/updates
    echo "  --- dnf5 check-upgrade ---"
    set +e
    dnf5 --installroot=/tmp/dom0root \
        --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
        --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
        --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
        --setopt=logdir=/tmp/dom0root/var/log \
        --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
        --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
        check-upgrade --exclude='qubes-template-*'
    rc_chk=$?
    echo "  check-upgrade exit code: $rc_chk"
    echo "  --- dnf5 upgrade --assumeno ---"
    dnf5 --installroot=/tmp/dom0root \
        --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
        --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
        --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
        --setopt=logdir=/tmp/dom0root/var/log \
        --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
        --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
        upgrade --exclude='qubes-template-*' --assumeno
    rc_upg=$?
    echo "  upgrade --assumeno exit code: $rc_upg"
    set -e
}

mkdir -p /tmp/pkgs
dnf5 -q download --releasever=41 --repo=fedora --destdir=/tmp/pkgs generic-logos xdg-desktop-portal-gtk xdg-desktop-portal >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=q43-current-testing --arch=x86_64 --destdir=/tmp/pkgs grub2 >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=q43-security-testing --arch=x86_64 --destdir=/tmp/pkgs qubes-core-dom0-linux >/dev/null 2>&1 || true
ls -la /tmp/pkgs/

test_repo_case "1. generic-logos ALONE (Fedora 41 primary key; Obsoletes: redhat-logos -> Qubes-signed qubes-artwork)" \
    /tmp/pkgs/generic-logos-*.rpm

test_repo_case "2. xdg-desktop-portal-gtk + xdg-desktop-portal ALONE (Fedora 41 primary key; Supplements: gtk3)" \
    /tmp/pkgs/xdg-desktop-portal-gtk-*.rpm /tmp/pkgs/xdg-desktop-portal-*.rpm

test_repo_case "3. xdg-desktop-portal-gtk + deps + real upgrade (qubes-core-dom0-linux from security-testing)" \
    /tmp/pkgs/xdg-desktop-portal-gtk-*.rpm /tmp/pkgs/xdg-desktop-portal-*.rpm /tmp/pkgs/qubes-core-dom0-linux-*.rpm

if ls /tmp/pkgs/grub2-*.rpm >/dev/null 2>&1; then
    test_repo_case "4. grub2 from q43-current-testing ALONE (Obsoletes: grub2 <= 1000:2.06-8.fc41 -> grub2-pc)" \
        /tmp/pkgs/grub2-*.rpm
fi

echo ""
echo "=== FULL UNIVERSE DNF5 UPGRADE DRY-RUN AGAINST STOCK DOM0 RPMDB (fedora + updates) ==="
set +e
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/etc/yum.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
    --releasever=41 --disablerepo='*' --enablerepo=fedora --enablerepo=updates \
    upgrade --exclude='qubes-template-*' --assumeno
echo "FULL FEDORA+UPDATES UPGRADE RC=$?"

echo ""
echo "=== FULL UNIVERSE DNF5 UPGRADE DRY-RUN (fedora + updates + updates-testing + updates-archive) ==="
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/etc/yum.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
    --releasever=41 --disablerepo='*' --enablerepo=fedora --enablerepo=updates --enablerepo=updates-testing --enablerepo=updates-archive \
    upgrade --exclude='qubes-template-*' --assumeno
echo "FULL FEDORA ALL UPGRADE RC=$?"

echo ""
echo "=== FULL UNIVERSE DNF5 UPGRADE DRY-RUN (ALL FEDORA + ALL QUBES R4.3) ==="
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/etc/yum.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
    --releasever=41 --disablerepo='*' --enablerepo=fedora --enablerepo=updates --enablerepo=updates-testing --enablerepo=updates-archive --enablerepo=q43-current --enablerepo=q43-current-testing --enablerepo=q43-security-testing --enablerepo=q43-unstable \
    upgrade --exclude='qubes-template-*' --assumeno
echo "FULL ALL REPOS UPGRADE RC=$?"
set -e
