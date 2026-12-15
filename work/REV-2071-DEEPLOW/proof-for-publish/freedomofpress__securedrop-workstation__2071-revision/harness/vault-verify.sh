# usage: bash -s DEV MOUNTPOINT: check the drive was unmounted, remount it, hash and remove the exported key
dev=$1; mnt=$2
if findmnt -rn -S "$dev" >/dev/null; then echo "$mnt: STILL MOUNTED"; else echo "$mnt: unmounted after the export"; fi
udisksctl mount -b "$dev" >/dev/null && echo "remounted $dev"
sha256sum "$mnt/SecureDrop.asc" 2>&1
sudo rm -f "$mnt/SecureDrop.asc"
find /run/media -name SecureDrop.asc 2>/dev/null | head
