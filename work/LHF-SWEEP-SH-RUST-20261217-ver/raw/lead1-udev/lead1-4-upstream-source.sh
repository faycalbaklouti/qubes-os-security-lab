#!/bin/bash
set -u
echo "== host: $(hostname) date: $(date -u +%FT%TZ)"
for ref in v255 v257 main; do
  echo "######## systemd $ref src/udev/udev-format.c: attribute substitution"
  timeout 30 curl -fsSL "https://raw.githubusercontent.com/systemd/systemd/$ref/src/udev/udev-format.c" | grep -n -A30 "case FORMAT_SUBST_ATTR" | grep -E "SUBST_ATTR|replace|whitespace|strip|delete_trailing"
  echo "######## systemd $ref ID_LOOP_BACKING_FILENAME in udev-builtin-blkid.c"
  timeout 30 curl -fsSL "https://raw.githubusercontent.com/systemd/systemd/$ref/src/udev/udev-builtin-blkid.c" | grep -n "ID_LOOP_BACKING_FILENAME" || echo "(absent)"
done
echo "######## first systemd NEWS section that mentions ID_LOOP_BACKING_FILENAME"
timeout 30 curl -fsSL https://raw.githubusercontent.com/systemd/systemd/main/NEWS | awk '/^CHANGES WITH/{v=$0} /ID_LOOP_BACKING_FILENAME/{print v": "$0}' | tail -3
echo "######## systemd main src/shared/udev-util.c udev_replace_chars"
timeout 30 curl -fsSL https://raw.githubusercontent.com/systemd/systemd/main/src/shared/udev-util.c | sed -n '/^size_t udev_replace_chars/,/^}/p'
echo "######## Linux privcmd_ioctl_mmap_batch: checks after gather_array"
timeout 30 curl -fsSL https://raw.githubusercontent.com/torvalds/linux/master/drivers/xen/privcmd.c | grep -n -A70 "^static long privcmd_ioctl_mmap_batch" | sed -n '35,75p'
