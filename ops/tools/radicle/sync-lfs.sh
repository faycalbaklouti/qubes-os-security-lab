#!/bin/sh
# Fetch every Git LFS object of the tracker (all refs, all history) from GitHub into the Radicle clone,
# check them, then publish the snapshot to the backups repo via sync-backups.sh.
# Called by sync-tracker.sh; can also run alone (passphrase on stdin or in RAD_PASSPHRASE).
set -eu
REPO=/srv/qubes-lab/radicle/qubes-os-security-lab
LFS_URL=https://github.com/faycalbaklouti/qubes-os-security-lab.git/info/lfs

if [ -z "${RAD_PASSPHRASE:-}" ]; then
	IFS= read -r RAD_PASSPHRASE || true
fi
export RAD_PASSPHRASE

cd "$REPO"
git -c lfs.url="$LFS_URL" lfs fetch --all origin
git lfs fsck --objects
missing=$(git lfs ls-files --all --long | awk '{print $1}' | LC_ALL=C sort -u | while read -r oid; do
	p=".git/lfs/objects/$(echo "$oid" | cut -c1-2)/$(echo "$oid" | cut -c3-4)/$oid"
	[ -s "$p" ] || echo "$oid"
done)
if [ -n "$missing" ]; then
	echo "LFS objects missing after fetch:" >&2
	echo "$missing" >&2
	exit 1
fi

"$(dirname "$0")/sync-backups.sh"
