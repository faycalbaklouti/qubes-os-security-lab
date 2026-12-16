#!/bin/bash
# Install one built template RPM in dom0, boot the template, check the pacman
# secret key directory on disk and normal pacman use, then remove it again.
# With SIGCHECK_DIR set, pacman checks the signed packages in that directory
# (copied into the template) instead of downloading from the mirrors.
# Usage (dom0, root): lab-check.sh <rpm> <template_name>
set -u
RPM="$1"
T="$2"
exec > >(tee -a "/var/tmp/pr83-lab-$T.log") 2>&1

echo "== $T start $(date -u +%FT%TZ) $(cat /etc/qubes-release) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum "$RPM"
exec 9>/root/e2e/LOCK
flock -w 1800 9 || { echo "LOCK busy"; exit 1; }
echo "$(date -u +%FT%TZ) pr83-test: install template $T from $(basename "$RPM") (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
qvm-template install --nogpgcheck "$RPM"
echo "rc qvm-template install=$?"
flock -u 9

qvm-prefs "$T" kernel
qvm-start "$T"
echo "rc qvm-start=$?"
if [ -n "${SIGCHECK_DIR:-}" ]; then
    qvm-copy-to-vm "$T" "$SIGCHECK_DIR"
    echo "rc qvm-copy-to-vm=$?"
fi
qvm-run -p -u root "$T" '
    set -u
    echo "template: $(grep -E "^NAME=" /etc/os-release) kernel $(uname -r)"
    echo "systemd: $(systemctl is-system-running)"
    echo "mount: $(findmnt -n -o FSTYPE,OPTIONS /etc/pacman.d/gnupg/private-keys-v1.d)"
    mkdir -p /mnt/r && mount --bind / /mnt/r
    echo "on-disk private-keys-v1.d: $(stat -c "mode=%a" /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d) $(lsattr -d /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d | cut -d" " -f1)"
    echo "on-disk secret key files:"
    find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -printf "  %s %p\n"
    echo "on-disk secret key file count: $(find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README | wc -l)"
    umount /mnt/r && rmdir /mnt/r
    d=$(ls -d /home/user/QubesIncoming/dom0/* 2>/dev/null | head -1)
    if [ -n "$d" ]; then
        sed "s/^#\?LocalFileSigLevel.*/LocalFileSigLevel = Required/" /etc/pacman.conf > /tmp/strict.conf
        grep -E "^LocalFileSigLevel" /tmp/strict.conf
        for p in "$d"/*.pkg.tar.zst; do
            pacman -U --noconfirm --noprogressbar --config /tmp/strict.conf "$p" 2>&1 | grep -E "error|signature|integrity|installing|reinstalling|warning"
            echo "rc pacman -U $(basename "$p") with LocalFileSigLevel=Required: ${PIPESTATUS[0]}"
        done
    else
        export http_proxy=http://127.0.0.1:8082 https_proxy=http://127.0.0.1:8082
        pacman -Sy --noconfirm --noprogressbar >/dev/null 2>&1; echo "rc pacman -Sy=$?"
        pacman -S --noconfirm --noprogressbar tree 2>&1 | grep -E "error|signature|installing"; echo "rc pacman -S tree (Arch package)=${PIPESTATUS[0]}"
        mkdir -p /var/tmp/sigcheck
        pacman -Sw --noconfirm --noprogressbar --cachedir /var/tmp/sigcheck qubes-vm-core 2>&1 | grep -E "error|signature|integrity|qubes-vm-core"; echo "rc pacman -Sw qubes-vm-core (Qubes package)=${PIPESTATUS[0]}"
    fi
'
echo "rc qvm-run=$?"
qvm-shutdown --wait --timeout 120 "$T"

flock -w 1800 9 || { echo "LOCK busy"; exit 1; }
qvm-template remove -y "$T"
echo "rc qvm-template remove=$?"
echo "$(date -u +%FT%TZ) pr83-test: removed template $T ($(rpm -q "qubes-template-$T" 2>&1)) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
flock -u 9
rm -f "$RPM"
echo "== $T done $(date -u +%FT%TZ); left: $(qvm-ls --raw-list | grep -c -x "$T") qubes named $T, $(rpm -qa "qubes-template-$T" | wc -l) rpms"
