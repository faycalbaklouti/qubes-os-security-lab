#!/bin/bash
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
ls /etc/yum.repos.d/
grep -h -E "^\[|^enabled|^baseurl|^metalink" /etc/yum.repos.d/qubes-dom0.repo 2>/dev/null | paste - - - - 2>/dev/null | head -20
rpm -qi qubes-core-admin-addon-whonix | grep -E "Version|Release|Build Date|Signature"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from repo: %{FROM_REPO}\n' qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure python3-qubesadmin qubes-core-qrexec-dom0 2>/dev/null
dnf repolist --enabled 2>/dev/null | head -12
