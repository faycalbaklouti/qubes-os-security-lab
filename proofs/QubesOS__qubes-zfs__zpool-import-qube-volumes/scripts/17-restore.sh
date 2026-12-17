#!/bin/bash
echo "### 17-restore $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
STOCK_LIBZFS=fc0b89fc379ff9070e78a6ba2c821a335c27304a551bb1c8fd63b9b2b0b455e1
cd /var/lib/qubes/updates/rpm || exit 1
P="zfs-2.4.5-1.fc41.x86_64.rpm libzfs7-2.4.5-1.fc41.x86_64.rpm libzpool7-2.4.5-1.fc41.x86_64.rpm libnvpair3-2.4.5-1.fc41.x86_64.rpm libuutil3-2.4.5-1.fc41.x86_64.rpm"
echo "the repository packages that qubes-dom0-update downloaded (signatures checked):"
rpm -K $P
rpm -Uvh --oldpackage --force $P
echo "rpm rc=$?"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date} on %{BUILDHOST}\n' zfs libzfs7 libzpool7 libnvpair3 libuutil3 zfs-dkms
LIB=$(rpm -ql libzfs7 | grep 'libzfs\.so\.7\.')
sha256sum $LIB
echo "libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: $(grep -c -a DM_UDEV_DISABLE_DISK_RULES_FLAG $LIB)"
rpm -V zfs libzfs7 libzpool7 libnvpair3 libuutil3 && echo "rpm -V: clean"
hosts=$(rpm -q --qf '%{BUILDHOST}\n' zfs libzfs7 libzpool7 libnvpair3 libuutil3 | sort -u | paste -sd' ')
if [ "$hosts" = reproducible ] && [ "$(sha256sum $LIB | cut -d' ' -f1)" = "$STOCK_LIBZFS" ]; then
  echo "RESTORE_DONE: the repository packages are installed"
else
  echo "RESTORE_FAILED: build hosts [$hosts]"
fi
