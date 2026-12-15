#!/bin/bash
echo "== where"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) date=$(date -u +%FT%TZ) ksm_dom0=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
cat /etc/qubes-release
echo "== packages"
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-client qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-db-dom0 xen-hypervisor libvirt-daemon-driver-libxl python3-libvirt 2>&1
rpm -q --qf '%{NAME} %{VERSION}-%{RELEASE} built %{BUILDTIME:date} vendor %{VENDOR} sig %{SIGPGP:pgpsig}\n' qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
uname -r
python3 --version
xl info | grep -E "xen_version|xen_extra|total_memory|free_memory|nr_cpus"
echo "== installed file hashes (sha256)"
P=$(python3 -c 'import qubes,os;print(os.path.dirname(os.path.dirname(qubes.__file__)))')
echo "path=$P"
cd $P && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py qubes/events.py qubes/__init__.py qubes/features.py qubes/vm/qubesvm.py qubes/ext/__init__.py qubes/vm/mix/dvmtemplate.py qubeswhonix/__init__.py qubeskicksecure/__init__.py
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure; echo "rpm -V rc=$?"
echo "== qubes"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL,MEMORY,MAXMEM 2>&1
echo "== tags of Whonix qubes"
for q in anon-whonix sys-whonix whonix-workstation-18 whonix-workstation-18-dvm whonix-gateway-18 work; do echo "$q: $(qvm-tags $q 2>&1 | tr '\n' ' ')"; done
echo "== features"
for q in whonix-workstation-18 whonix-gateway-18 debian-13-xfce fedora-44-xfce anon-whonix; do echo "$q: $(qvm-features $q 2>&1 | grep -E 'whonix|kicksecure|gui-events|os-distribution|template-name' | tr '\n' ' ')"; done
echo "== policy files"
ls -la /etc/qubes/policy.d/
echo "== memory"
free -m | head -2
xl list
