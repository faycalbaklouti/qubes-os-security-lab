#!/bin/bash
set -euo pipefail
dnf5 -y -q install python3 createrepo_c rpm-libs rpm-sequoia cpio >/dev/null 2>&1

rm -rf /tmp/dom0root
cp -a /w/dom0root /tmp/dom0root
mkdir -p /tmp/dom0root/var/lib/qubes/updates/rpm /tmp/dom0root/var/cache/libdnf5 /tmp/dom0root/var/lib/dnf /tmp/dom0root/var/log /tmp/dom0root/var/lib
ln -sfn ../../usr/lib/sysimage/rpm /tmp/dom0root/var/lib/rpm

echo "=== 1. INSPECT CANDIDATES ==="
rpm --root=/tmp/dom0root -q python3-libdnf python3-libdnf5 libdnf5 dnf5 gtk3 qubes-artwork || true
echo "--- whatrequires python3-libdnf / python-libdnf ---"
rpm --root=/tmp/dom0root -q --whatrequires python3-libdnf || true
rpm --root=/tmp/dom0root -q --whatrequires python-libdnf || true

mkdir -p /tmp/pkgs /tmp/dl /tmp/keydb
dnf5 -q download --releasever=41 --repo=fedora --arch=noarch --destdir=/tmp/pkgs generic-logos >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=fedora --arch=x86_64 --destdir=/tmp/pkgs python3-libdnf5 libdnf5 xdg-desktop-portal-gtk xdg-desktop-portal >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=updates-testing --arch=x86_64 --destdir=/tmp/pkgs libbytesize >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=fedora --arch=x86_64 --destdir=/tmp/pkgs gtk3 >/dev/null 2>&1 || true
dnf5 -q download --releasever=41 --repo=updates --arch=x86_64 --destdir=/tmp/pkgs gtk3 >/dev/null 2>&1 || true
ls -la /tmp/pkgs/

echo "--- generic-logos metadata ---"
rpm -qp --provides --obsoletes --requires --conflicts /tmp/pkgs/generic-logos-*.rpm 2>/dev/null || true
echo "--- python3-libdnf5 (fedora GA <public-ip>) metadata ---"
rpm -qp --provides --obsoletes --requires --conflicts /tmp/pkgs/python3-libdnf5-*.rpm 2>/dev/null || true
echo "--- xdg-desktop-portal-gtk metadata ---"
rpm -qp --provides --supplements --requires /tmp/pkgs/xdg-desktop-portal-gtk-*.rpm 2>/dev/null || true

run_case() {
    local label="$1"
    shift
    local extra_opts="$1"
    shift
    echo ""
    echo "============================================================"
    echo "CASE: $label"
    echo "============================================================"
    rm -rf /tmp/dom0root/var/lib/qubes/updates/rpm/* /tmp/dom0root/var/lib/qubes/updates/repodata /tmp/dbg
    for f in "$@"; do
        cp "$f" /tmp/dom0root/var/lib/qubes/updates/rpm/
    done
    createrepo_c -q /tmp/dom0root/var/lib/qubes/updates
    set +e
    echo "  -- check-upgrade --"
    dnf5 --installroot=/tmp/dom0root \
        --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
        --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
        --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
        --setopt=logdir=/tmp/dom0root/var/log \
        --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
        $extra_opts \
        --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
        check-upgrade --exclude='qubes-template-*'
    echo "  check-upgrade rc=$?"
    echo "  -- upgrade --assumeno --"
    dnf5 --installroot=/tmp/dom0root \
        --setopt=reposdir=/tmp/dom0root/etc/yum.real.repos.d \
        --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
        --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
        --setopt=logdir=/tmp/dom0root/var/log \
        --setopt=obsoletes=1 --setopt=best=1 --setopt=allow_vendor_change=1 --setopt=install_weak_deps=1 \
        $extra_opts \
        --setopt=qubes-dom0-cached.baseurl=file:///tmp/dom0root/var/lib/qubes/updates \
        upgrade --exclude='qubes-template-*' --assumeno
    echo "  upgrade rc=$?"
    set -e
}

run_case "A: generic-logos alone (debug_solver=1)" "--setopt=debug_solver=1 --setopt=debugdir=/tmp/dbg" /tmp/pkgs/generic-logos-*.rpm
echo "--- debugsolver testcase.t for generic-logos ---"
cat /tmp/dbg/testcase.t 2>/dev/null || true

run_case "B: python3-libdnf5-<public-ip> alone" "" /tmp/pkgs/python3-libdnf5-*.rpm
run_case "C: python3-libdnf5-<public-ip> + libdnf5-<public-ip>" "" /tmp/pkgs/python3-libdnf5-*.rpm /tmp/pkgs/libdnf5-*.rpm

run_case "D: libbytesize upgrade + xdg-desktop-portal-gtk + xdg-desktop-portal (default autodetect=1)" "" \
    /tmp/pkgs/libbytesize-*.rpm /tmp/pkgs/xdg-desktop-portal-gtk-*.rpm /tmp/pkgs/xdg-desktop-portal-*.rpm

run_case "E: libbytesize upgrade + xdg-desktop-portal-gtk + xdg-desktop-portal (autodetect=0 control)" "--setopt=exclude_from_weak_autodetect=0" \
    /tmp/pkgs/libbytesize-*.rpm /tmp/pkgs/xdg-desktop-portal-gtk-*.rpm /tmp/pkgs/xdg-desktop-portal-*.rpm

echo ""
echo "=== CHECK xdg-desktop-portal-gtk FULL DEPS AGAINST STOCK DOM0 ==="
set +e
dnf5 --installroot=/tmp/dom0root \
    --setopt=reposdir=/etc/yum.repos.d \
    --setopt=cachedir=/tmp/dom0root/var/cache/libdnf5 \
    --setopt=persistdir=/tmp/dom0root/var/lib/dnf \
    --setopt=logdir=/tmp/dom0root/var/log \
    --releasever=41 --disablerepo='*' --enablerepo=fedora --enablerepo=updates \
    install --assumeno xdg-desktop-portal-gtk
echo "install xdg-desktop-portal-gtk rc=$?"
set -e

echo ""
echo "=== CHECK IF ANY PACKAGE IN FEDORA 41 HAS Obsoletes: ON A FILE PATH OR Supplements: ON A FILE PATH ==="
python3 - <<'PY'
import glob, os
for ext in ("obs", "supp"):
    file_deps = []
    for p in sorted(glob.glob(f"/w/dump/*.{ext}")):
        repo = os.path.basename(p)[:-len(ext)-1]
        cur = None
        for line in open(p):
            line = line.rstrip("\n")
            if line.startswith("@@"):
                cur = line[2:]
            elif "/" in line and not line.startswith("("):
                file_deps.append((repo, cur, line))
    print(f"*.{ext} with '/': {len(file_deps)}", file_deps[:15])
PY
