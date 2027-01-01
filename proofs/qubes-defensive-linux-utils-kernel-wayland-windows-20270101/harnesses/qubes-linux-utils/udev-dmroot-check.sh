#!/bin/bash
# Checks for udev/qubes-dmroot-udev: the command that reloads the new rule
# for the running system must name a path that exists for a partition.
#
# usage: udev-dmroot-check.sh SCRIPT
set -o errexit -o nounset -o pipefail

script="$1"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

[ "$(id -u)" -eq 0 ] || { echo "SETUP ERROR: needs root for a mount namespace" >&2; exit 2; }
unshare --mount --propagation private -- true \
   || { echo "SETUP ERROR: unshare --mount does not work here" >&2; exit 2; }

: > "${tmp}/udevadm.log"
unshare --mount --propagation private -- \
   bash "${here}/udev-dmroot-inner.sh" "${script}" "${tmp}/udevadm.log" \
   || { echo "SETUP ERROR: the script did not run to the end" >&2; exit 2; }

status=1
grep -qx 'udevadm trigger --action=change /sys/class/block/xvda3' "${tmp}/udevadm.log" && status=0
echo "trigger command: $(grep trigger "${tmp}/udevadm.log")" >&2
printf 'CASE fix-trigger-names-the-partition-under-sys-class-block %s\n' \
   "$([ "${status}" -eq 0 ] && echo PASS || echo FAIL)"
trigger_status="${status}"

# Kernel fact behind the fix, shown on this machine: a partition has an entry
# under /sys/class/block but none under /sys/block.
img="${tmp}/disk.img"
truncate -s 16M "${img}"
printf 'label: gpt\n,4M\n' | sfdisk --quiet "${img}" >/dev/null
where="$(unshare --mount --propagation private -- \
   bash "${here}/sysfs-partition-inner.sh" "${img}")" \
   || { echo "SETUP ERROR: cannot attach a partitioned loop device" >&2; exit 2; }
printf 'CASE keep-partition-is-not-listed-under-sys-block %s\n' \
   "$([ "${where}" = not-in-sys-block ] && echo PASS || echo FAIL)"
[ "${trigger_status}" -eq 0 ] && [ "${where}" = not-in-sys-block ]
