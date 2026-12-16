#!/bin/bash
# Build one Arch Linux template the way builderv2's template plugin does
# (make -C plugins/template prepare build-rootimg build-rpm, with the
# environment the plugin passes for archlinux and the community release
# config: use-qubes-repo 4.3 testing, default flavor, partitioned root),
# then inspect the finished root image.
# Usage (inside the container, as root): run-arm.sh <arm> <template_name>
set -u
ARM="$1"
NAME="$2"
exec > >(tee -a /out/build.log) 2>&1

say() { echo "[$ARM] $*"; }

wait_part() {
    local dev="$1" i
    udevadm settle --exit-if-exists="$dev" 2>/dev/null || true
    for i in $(seq 100); do [ -b "$dev" ] && return 0; sleep 0.2; done
    return 1
}

say "start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
rpm -q gnupg2 e2fsprogs util-linux rpm-build bsdtar dosfstools
grep -E '^(NAME|VERSION)=' /etc/os-release

mkdir -p /builder/plugins /builder/sources /builder/build /builder/cache /builder/repository /work
tar -xf /src/builderv2-template.tar -C /builder/plugins
tar -xf "/src/builder-archlinux-$ARM.tar" -C /builder/sources
say "builder-archlinux tree: $(cat /builder/sources/builder-archlinux/.tree)"
say "builderv2 template plugin: $(cat /builder/plugins/template/.commit)"

if [ "$ARM" = reuse ]; then
    say "STEP leave a stock-populated bootstrap in the cache, as a stock build does"
    mkdir -p /builder/stock-src
    tar -xf /src/builder-archlinux-stock.tar -C /builder/stock-src
    (
        export CACHE_DIR=/builder/cache KEYS_DIR=/builder/stock-src/builder-archlinux/keys
        export TEMPLATE_CONTENT_DIR=/builder/stock-src/builder-archlinux/template_archlinux
        export ARCHLINUX_SRC_PREFIX=https://geo.mirror.pkgbuild.com VERBOSE=0 DEBUG=0
        "$TEMPLATE_CONTENT_DIR/00_prepare.sh" >/dev/null
        "$TEMPLATE_CONTENT_DIR/arch-chroot-lite" /builder/cache/bootstrap /bin/sh -c \
            "pacman-key --init && pacman-key --populate" >/dev/null 2>&1
    )
    chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
    say "stock bootstrap secret key files on disk before the build: $(find /builder/cache/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README | wc -l)"
    cp -a /builder/cache/bootstrap/etc/pacman.d/gnupg /work/stock-bkr && chmod 700 /work/stock-bkr
    say "stock bootstrap secret key: $(gpg --homedir /work/stock-bkr --batch --no-permission-warning --no-auto-check-trustdb --list-secret-keys --with-colons 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')"
fi

export DIST=archlinux DISTRIBUTION=archlinux DIST_CODENAME=archlinux DIST_NAME=archlinux DIST_VER=rolling
export TEMPLATE_NAME="$NAME" TEMPLATE_VERSION=4.3.0 TEMPLATE_FLAVOR= TEMPLATE_OPTIONS=
export INSTALL_DIR=/builder/mnt ARTIFACTS_DIR=/builder/build PLUGINS_DIR=/builder/plugins PACKAGES_DIR=/builder/repository
export DISCARD_PREPARED_IMAGE=1 BUILDER_TURBO_MODE=1 CACHE_DIR=/builder/cache RELEASE=4.3
export TEMPLATE_SCRIPTS_DIR=/builder/plugins/template/scripts TEMPLATE_ROOT_WITH_PARTITIONS=1
export USE_QUBES_REPO_VERSION=4.3 USE_QUBES_REPO_TESTING=1
export TEMPLATE_CONTENT_DIR=/builder/sources/builder-archlinux/template_archlinux
export KEYS_DIR=/builder/sources/builder-archlinux/keys
export ARCHLINUX_MIRROR=https://geo.mirror.pkgbuild.com,https://america.mirror.pkgbuild.com,https://europe.mirror.pkgbuild.com
export ARCHLINUX_SRC_PREFIX=https://geo.mirror.pkgbuild.com
export VERBOSE=1 DEBUG=0
export TEMPLATE_TIMESTAMP="${TEMPLATE_TIMESTAMP:-$(date -u +%Y%m%d%H%M)}"
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

say "STEP build-rootimg (00_prepare, 01_install_core, 02_install_groups, 04_install_qubes, 09_cleanup)"
make -C /builder/plugins/template prepare build-rootimg
rc=$?
say "RESULT build-rootimg rc=$rc"

IMG="/builder/build/qubeized_images/$NAME/root.img"
if [ "$rc" -ne 0 ] || [ ! -f "$IMG" ]; then
    say "no image, stopping"
    exit 1
fi
ls -ls "$IMG"

say "STEP inspect the finished root image (read-only)"
LOOP=$(losetup -P -r -f --show "$IMG")
wait_part "${LOOP}p3"
mkdir -p /inspect
mount -o ro,noload "${LOOP}p3" /inspect
K=/inspect/etc/pacman.d/gnupg
say "image private-keys-v1.d: $(stat -c 'mode=%a owner=%U' "$K/private-keys-v1.d") attrs=$(lsattr -d "$K/private-keys-v1.d" | cut -d' ' -f1)"
find "$K/private-keys-v1.d" -mindepth 1 -printf '  %M %s %p\n'
say "image secret key files on disk: $(find "$K/private-keys-v1.d" -type f ! -name README | wc -l)"
rm -rf /work/kr && cp -a "$K" /work/kr && chmod 700 /work/kr
G=(gpg --homedir /work/kr --batch --no-permission-warning --no-auto-check-trustdb)
say "image gpg secret keys:"
"${G[@]}" --list-secret-keys --with-colons 2>/dev/null | grep -E '^(sec|fpr|uid)' | cut -d: -f1,2,10 || true
say "image pacman@localhost public keys:"
"${G[@]}" --list-keys --with-colons pacman@localhost 2>/dev/null | grep -E '^(pub|fpr)' | cut -d: -f1,2,10 || true
gpg --homedir /work/kr --batch --no-permission-warning --check-trustdb >/dev/null 2>&1 || true
say "image validity of the Qubes 4.3 key F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0: $("${G[@]}" --list-keys --with-colons F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0 2>/dev/null | awk -F: '/^pub/{print $2}')"
masters=0; masters_full=0
while IFS=: read -r fpr _rest; do
    [ -n "$fpr" ] || continue
    masters=$((masters + 1))
    v=$("${G[@]}" --list-keys --with-colons "$fpr" 2>/dev/null | awk -F: '/^pub/{print $2}')
    [ "$v" = f ] && masters_full=$((masters_full + 1))
done < /inspect/usr/share/pacman/keyrings/archlinux-trusted
say "image Arch master keys with full validity: $masters_full of $masters"
say "image public keys in keyring: $("${G[@]}" --list-keys --with-colons 2>/dev/null | grep -c '^pub')"
say "image openpgp-revocs.d: $(find "$K/openpgp-revocs.d" -type f 2>/dev/null | wc -l) files"
"${G[@]}" --list-keys --with-colons 2>/dev/null | awk -F: '/^pub/{v=$2; c=$12; getline; if ($1 == "fpr") print $10, v, c}' | sort > /out/keyring.txt
"${G[@]}" --list-keys --with-colons pacman@localhost 2>/dev/null | awk -F: '/^fpr/{print $10}' > /work/masters.txt
grep -v -F -f /work/masters.txt /out/keyring.txt > /out/keyring-without-local-master.txt
say "image keys other than the local master keys: $(wc -l < /out/keyring-without-local-master.txt), disabled: $(awk '$3 ~ /D/' /out/keyring-without-local-master.txt | wc -l), full validity: $(awk '$2 == "f"' /out/keyring-without-local-master.txt | wc -l)"
say "image archlinux-keyring: $(ls /inspect/var/lib/pacman/local | grep -E '^archlinux-keyring-')"
say "image qubes keyring files: $(ls -l /inspect/usr/share/pacman/keyrings/ 2>/dev/null | awk '/qubesos/{print $9"="$5}' | tr '\n' ' ')"
umount /inspect
losetup -d "$LOOP"

say "STEP build host and bootstrap state"
BK=/builder/cache/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d
say "bootstrap private-keys-v1.d attrs=$(lsattr -d "$BK" 2>&1 | cut -d' ' -f1) secret key files=$(find "$BK" -type f ! -name README 2>/dev/null | wc -l)"
if [ -d /builder/cache/bootstrap/etc/pacman.d/gnupg ]; then
    rm -rf /work/bkr && cp -a /builder/cache/bootstrap/etc/pacman.d/gnupg /work/bkr && chmod 700 /work/bkr
    say "bootstrap gpg secret keys:"
    gpg --homedir /work/bkr --batch --no-permission-warning --no-auto-check-trustdb --list-secret-keys --with-colons 2>/dev/null | grep -E '^fpr' | cut -d: -f10 | head -1 || true
fi
say "build host /etc/pacman.d/gnupg/private-keys-v1.d: $( [ -d /etc/pacman.d/gnupg/private-keys-v1.d ] && lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d | cut -d' ' -f1 || echo absent)"
say "removing the cached bootstrap: $(rm -rf /builder/cache/bootstrap 2>&1 && echo ok)"

say "STEP normal use: pacman in a copy of the image, ramfs mounted as the template's fstab does at boot"
cp --sparse=always "$IMG" /work/check.img
LOOP=$(losetup -P -f --show /work/check.img)
wait_part "${LOOP}p3"
mkdir -p /check
mount "${LOOP}p3" /check
mount -t ramfs -o mode=000,nosuid,noexec,nodev pacman-privkeys /check/etc/pacman.d/gnupg/private-keys-v1.d
mount --bind /dev /check/dev
mount -t proc proc /check/proc
mount -t sysfs sys /check/sys
cp /check/etc/resolv.conf /work/resolv.conf.image
cp /etc/resolv.conf /check/etc/resolv.conf
chroot /check /bin/bash -c '
    pacman -Sy --noconfirm --noprogressbar
    echo "rc pacman -Sy=$?"
    pacman -S --noconfirm --noprogressbar tree
    echo "rc pacman -S tree (Arch package)=$?"
    mkdir -p /var/tmp/sigcheck
    pacman -Sw --noconfirm --noprogressbar --cachedir /var/tmp/sigcheck qubes-vm-core
    echo "rc pacman -Sw qubes-vm-core (Qubes package)=$?"
    pacman-key --list-sigs F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0 2>&1 | grep -E "^(pub|uid|sig)" | head -6
'
pkill gpg-agent 2>/dev/null || true
umount /check/sys /check/proc /check/dev /check/etc/pacman.d/gnupg/private-keys-v1.d /check
losetup -d "$LOOP"
rm -f /work/check.img

if [ "${NO_RPM:-0}" != 1 ]; then
    say "STEP build-rpm"
    make -C /builder/plugins/template build-rpm
    rc=$?
    say "RESULT build-rpm rc=$rc"
    find /builder/build/rpmbuild/RPMS -name '*.rpm' -printf '%s %p\n'
    cp /builder/build/rpmbuild/RPMS/noarch/*.rpm /out/ 2>/dev/null || true
    sha256sum /out/*.rpm 2>/dev/null
fi

# Let podman remove the container: the unpatched arch-chroot-lite leaves an
# immutable directory on the build host's /etc (recorded above).
chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
say "done $(date -u +%FT%TZ)"
