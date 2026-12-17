#!/bin/bash
NAME=${1:?rpm dir under /root/zfs-test/rpms}
echo "### 16-install $NAME $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
cd /root/zfs-test/rpms/$NAME || exit 1
sha256sum *.rpm
echo "pools imported: $(zpool list -H -o name | paste -sd' ')"
rpm -Uvh --force --oldpackage zfs-2.4.5-*.rpm libzfs7-2.4.5-*.rpm libzpool7-2.4.5-*.rpm libnvpair3-2.4.5-*.rpm libuutil3-2.4.5-*.rpm
echo "rpm rc=$?"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date} on %{BUILDHOST}\n' zfs libzfs7 libzpool7 libnvpair3 libuutil3
LIB=$(rpm -ql libzfs7 | grep 'libzfs\.so\.7\.')
sha256sum $LIB
echo "libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: $(grep -c -a DM_UDEV_DISABLE_DISK_RULES_FLAG $LIB)"
echo "libzfs links: $(ldd $LIB | grep -o 'libudev[^ ]*' | paste -sd' ')"
rpm -V zfs libzfs7 libzpool7 libnvpair3 libuutil3 && echo "rpm -V: clean"
echo "INSTALL_DONE $NAME"
