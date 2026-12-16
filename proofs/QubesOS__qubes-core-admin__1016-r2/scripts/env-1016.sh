set -u
echo "== $(date -u +%FT%TZ) test system (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
cat /etc/qubes-release
echo "xen: $(xl info 2>/dev/null | awk -F': ' '/^xen_version/ {print $2}'); dom0 kernel: $(uname -r); dom0 memory: $(xl list 0 2>/dev/null | awk 'NR==2 {print $3}') MiB; host CPUs: $(xl info 2>/dev/null | awk -F': ' '/^nr_cpus/ {print $2}')"
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-qrexec-dom0 xen-runtime
echo "KSM in dom0: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 'not available')"
echo "xen_gntalloc limit: $(cat /sys/module/xen_gntalloc/parameters/limit 2>/dev/null)"
echo "test qubes: $(for q in test-clock test-call1; do echo "$q: template=$(qvm-prefs $q template) vcpus=$(qvm-prefs $q vcpus) memory=$(qvm-prefs $q memory) netvm=[$(qvm-prefs $q netvm)]"; done | tr '\n' ';')"
