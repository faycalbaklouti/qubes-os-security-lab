#!/bin/bash
set -uo pipefail
echo "### cc-check $(date -u +%FT%TZ)"
rpm -q gcc systemd-devel libblkid-devel
mkdir /tmp/z && tar xf /b/src/zfs-2.4.5.tar.gz -C /tmp/z --strip-components=1 && cd /tmp/z || exit 1
patch -p1 < /p/openzfs.diff || exit 1
./configure --with-config=user > /tmp/configure.log 2>&1 || { tail -20 /tmp/configure.log; exit 1; }
grep -E "HAVE_LIBUDEV|HAVE_UDEV_DEVICE_GET_IS_INITIALIZED" zfs_config.h
OBJ=lib/libzutil/os/linux/libzutil_la-zutil_import_os.lo
echo "=== with libudev"
make -j8 "$OBJ" 2>&1 | tail -12
echo "make rc=${PIPESTATUS[0]}"
ls -la lib/libzutil/os/linux/.libs/libzutil_la-zutil_import_os.o 2>&1
nm lib/libzutil/os/linux/.libs/libzutil_la-zutil_import_os.o | grep -E "should_skip|udev_device_get_is_initialized|udev_device_new_from_devnum"
echo "=== without libudev (HAVE_LIBUDEV undefined in zfs_config.h)"
sed -i 's|^#define HAVE_LIBUDEV 1|/* #undef HAVE_LIBUDEV */|' zfs_config.h
grep -E "HAVE_LIBUDEV" zfs_config.h
rm -f "$OBJ" lib/libzutil/os/linux/.libs/libzutil_la-zutil_import_os.o
make "$OBJ" 2>&1 | grep -E "error|Error|warning" | head -12
echo "make rc=${PIPESTATUS[0]}"
echo "CC_CHECK_DONE"
