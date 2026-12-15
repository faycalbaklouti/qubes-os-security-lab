#!/bin/bash
# Runs the workaround commands of QubesOS/qubes-issues#11407 in dom0 exactly as published (one command
# per line of the file given as the first argument), as the dom0 user, then restores /boot and
# /etc/dracut.conf.d. Run as root.
set -u
commands=$1
user=${2:-user}
keep=$(mktemp -d /var/tmp/boot-before.XXXXXX)

manifest() { (cd /boot && find . -xdev -type f -print0 | sort -z | xargs -0 sha256sum); }
contents() {
    for img in /boot/initramfs-*.img; do
        echo "$img: $(lsinitrd "$img" | grep -c '\.ko') kernel modules, $(lsinitrd "$img" | grep -c 'etc/lvm/devices/system.devices$') LVM devices file"
    done
}
as_user() {
    echo "\$ $1"
    runuser -l "$user" -c "$1" < /dev/null
    echo "(exit code $?)"
}
restore() {
    echo "### restore"
    rm -f /etc/dracut.conf.d/lvm-devices.conf
    cp -a "$keep"/initramfs-*.img /boot/
    sync
    if manifest | cmp -s - "$keep/manifest"; then
        echo "every file in /boot has the sha256 it had before; files in /etc/dracut.conf.d: $(ls /etc/dracut.conf.d | wc -l)"
        rm -rf "$keep"
    else
        echo "RESTORE FAILED; the images from before are in $keep"
        manifest | diff "$keep/manifest" -
    fi
}

echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kernel=$(uname -r)"
rpm -q qubes-release qubes-core-dom0-linux dracut lvm2
echo "files in /etc/dracut.conf.d: $(ls /etc/dracut.conf.d | wc -l)"
grep -H '^hostonly=' /usr/lib/dracut/dracut.conf.d/*.conf
manifest > "$keep/manifest"
cp -a /boot/initramfs-*.img "$keep"/ || exit 1
for img in "$keep"/initramfs-*.img; do
    grep -q "^$(sha256sum < "$img" | cut -d' ' -f1)  ./$(basename "$img")\$" "$keep/manifest" || { echo "the copy of $img differs"; exit 1; }
done

echo "### before"
sha256sum /boot/initramfs-*.img
contents
as_user "$(tail -n 1 "$commands")"

trap restore EXIT
echo "### the commands as published, run as $user"
while IFS= read -r line <&3; do
    start=$(date +%s)
    as_user "$line"
    echo "(took $(( $(date +%s) - start )) s)"
done 3< "$commands"

echo "### after"
sha256sum /boot/initramfs-*.img
contents
echo "sha256 of the devices file in the image of the running kernel, then of /etc/lvm/devices/system.devices:"
lsinitrd -f etc/lvm/devices/system.devices | sha256sum
sha256sum < /etc/lvm/devices/system.devices
echo "files in /boot with a new sha256:"
manifest | diff "$keep/manifest" - | sed -n 's/^> [0-9a-f]*  //p'
