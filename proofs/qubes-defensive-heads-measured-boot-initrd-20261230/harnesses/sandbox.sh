#!/bin/bash
## sandbox.sh HEADS_CHECKOUT HARNESS [ARGS...]
##
## Runs HARNESS (a script of this folder) against the real scripts of a Heads
## checkout, in a private mount namespace that looks like the Heads initramfs:
##   /etc/functions.sh and /etc/gui_functions.sh are the files of the checkout,
##   /tmp, /boot and /etc are private copies, /dev/console is /dev/null,
##   and the BusyBox applets that Heads ships are first in PATH.
## Nothing outside the namespace is written. The exit status is the one of
## HARNESS: 0 when the checkout is safe, not 0 when the problem is there.
##
## Needs root (or a user namespace that maps root), unshare, busybox, gpg.

if [ -z "$HEADS_SANDBOX_INNER" ]; then
	[ $# -ge 2 ] || { echo "usage: $0 HEADS_CHECKOUT HARNESS [ARGS...]" >&2; exit 2; }
	export HEADS_SANDBOX_INNER=1
	export HEADS_SRC="$(cd "$1" && pwd)"
	export HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
	export HARNESS_WORK="$(mktemp -d "${TMPDIR:-/tmp}/heads-sandbox.XXXXXXXX")"
	trap 'rm -rf "$HARNESS_WORK"' EXIT
	shift
	unshare -m --propagation private "$0" "$@" < /dev/null
	exit $?
fi

set -e
HARNESS="$1"
shift

## keep the scratch folder reachable, then give the scripts their own /tmp
mount -t tmpfs tmpfs /mnt
mkdir /mnt/work /mnt/etc /mnt/src /mnt/harness
mount --bind "$HARNESS_WORK" /mnt/work
mount --bind "$HEADS_SRC" /mnt/src
mount --bind "$HARNESS_DIR" /mnt/harness
HEADS_SRC=/mnt/src
HARNESS_DIR=/mnt/harness
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /boot
mount -t tmpfs tmpfs /root
mount --bind /dev/null /dev/console
## Heads images without a GUI have no whiptail: the scripts then ask on the console
for w in /bin/whiptail /usr/bin/whiptail /bin/fbwhiptail; do [ -e "$w" ] && mount --bind /dev/null "$w" || true; done
cp -a /etc/. /mnt/etc/
mount --bind /mnt/etc /etc
cp "$HEADS_SRC/initrd/etc/functions.sh" "$HEADS_SRC/initrd/etc/gui_functions.sh" /etc/

## the BusyBox applets of the Heads initramfs come before the host tools
mkdir /mnt/work/applets /mnt/work/stubs
for a in awk basename cmp cut dd diff dirname find grep head mktemp sed sort stat tail tee tr wc xargs sha256sum; do
	busybox --list | grep -qx "$a" && ln -s "$(command -v busybox)" "/mnt/work/applets/$a"
done
export PATH="/mnt/work/stubs:$HEADS_SRC/initrd/bin:/mnt/work/applets:$PATH"
export HEADS_SRC HARNESS_DIR
export WORK=/mnt/work
touch /tmp/config
mkdir -p /tmp/kexec /tmp/secret

cd /tmp
bash "$HARNESS_DIR/$HARNESS" "$@"
