set -u
echo "== $(date -u +%FT%TZ) setup for the preloaded-disposable firewall test; dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; xl info | grep -E 'xen_version|total_memory|free_memory'
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-qrexec-dom0
echo "ksm in dom0: $(cat /sys/kernel/mm/ksm/run)"
mkdir -p /root/prtest/rpms
cp -n /root/prtest/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm /root/prtest/rpms/
cp -a /var/lib/qubes/qubes.xml /root/prtest/qubes.xml.before
(cd /root/prtest/rpms && rpm -K qubes-core-dom0-4.3.53-1.fc41.noarch.rpm && sha256sum *.rpm)
qvm-create --class AppVM --template fedora-44-xfce --label red test-dvm; echo "qvm-create test-dvm rc=$?"
qvm-prefs test-dvm template_for_dispvms True
qvm-prefs test-dvm qrexec_timeout 240
qvm-create --class AppVM --template fedora-44-xfce --label yellow test-app; echo "qvm-create test-app rc=$?"
echo "test-dvm: class=$(qvm-ls --raw-data --fields class test-dvm) template_for_dispvms=$(qvm-prefs test-dvm template_for_dispvms) netvm=$(qvm-prefs test-dvm netvm) memory=$(qvm-prefs test-dvm memory) vcpus=$(qvm-prefs test-dvm vcpus) qrexec_timeout=$(qvm-prefs test-dvm qrexec_timeout)"
echo "test-dvm firewall: $(qvm-firewall --raw test-dvm list | tr '\n' ';')"
echo "dom0 preload settings: $(qvm-features dom0 | grep preload | tr -s ' ' | tr '\n' ';')"
echo "ping target 10.0.2.2 is the uplink gateway of sys-net: $(qvm-run -p --no-gui -u root sys-net 'ip route show default' </dev/null | cut -d' ' -f1-5)"
echo "agent in the template: $(qvm-run -p --no-gui -u root sys-net 'rpm -q qubes-core-agent qubes-core-agent-networking' </dev/null | tr '\n' ' ')"
