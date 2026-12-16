#!/bin/sh
set -u
REPOS=${REPOS:?}
cd "$REPOS"
S=qubes-vmm-xen-stubdom-linux; A=qubes-core-admin; U=qubes-app-linux-usb-proxy
show() {
  repo=$1 rev=$2 path=$3 first=$4 last=$5
  echo "\$ git -C $repo show $rev:$path | sed -n '$first,${last}p'"
  git -C "$repo" show "$rev:$path" | awk -v a="$first" -v b="$last" 'NR>=a && NR<=b {printf "%d: %s\n", NR, $0}'
  echo
}
echo "checked $(date -u +%FT%TZ) in clones of the QubesOS repositories on GitHub"
for r in $S $A $U; do
  printf '%s fetched %s\n' "$r" "$(stat -c %y "$r/.git/FETCH_HEAD" 2>/dev/null | cut -d. -f1)"
done
echo
for r in $S $A $U; do
  echo "== $r origin/release4.3 = $(git -C $r rev-parse origin/release4.3) ($(git -C $r log -1 --format=%cI origin/release4.3))"
done
echo "== $S origin/main = $(git -C $S rev-parse origin/main) ($(git -C $S log -1 --format=%cI origin/main))"
echo
echo "== Submodules pinned by $S at release4.3"
echo "\$ git -C $S ls-tree -r origin/release4.3 | grep ' commit '"
git -C $S ls-tree -r origin/release4.3 | grep ' commit '
echo
echo "== Which HVMs get the full stubdomain kernel (dom0 libvirt template)"
show $A origin/release4.3 templates/libvirt/xen.xml 216 223
echo "== Where dom0 sends a USB attach (USB proxy in dom0)"
show $U origin/release4.3 qubesusbproxy/core3ext.py 721 733
echo "== The full flavor builds libusb and the qrexec agent"
show $S origin/release4.3 Makefile.stubdom 24 43
echo "== What the root file system installs, by flavor"
show $S origin/release4.3 rootfs/gen 86 93
show $S origin/release4.3 rootfs/gen 111 115
show $S origin/release4.3 rootfs/gen 133 141
echo "== USB hot-plug helper"
show $S origin/release4.3 helpers/qusb.sh 1 8
echo "== Bridge and DHCP server in the stubdomain"
show $S origin/release4.3 rootfs/init 74 102
show $S origin/release4.3 rootfs/qemu-ifup 1 7
echo "\$ git -C $S grep -n -i -w -E 'stp|stp_state' origin/release4.3 -- rootfs helpers"
git -C $S grep -n -i -w -E 'stp|stp_state' origin/release4.3 -- rootfs helpers || echo "(no match)"
echo
echo "== QEMU sandbox and the control socket proxy"
show $S origin/release4.3 rootfs/init 186 192
show $S origin/release4.3 rootfs/init 211 212
echo "== usb-import at the pinned usbproxy commit"
P=$(git -C $S ls-tree origin/release4.3 usbproxy | awk '{print $3}')
show $U "$P" src/usb-import 76 82
show $U "$P" src/usb-import 117 146
show $U "$P" src/usb-import 156 158
echo "== BusyBox version set by $S at release4.3"
echo "\$ git -C $S grep -n 'BUSYBOX_VERSION' origin/release4.3"
git -C $S grep -n 'BUSYBOX_VERSION' origin/release4.3 | head -5
