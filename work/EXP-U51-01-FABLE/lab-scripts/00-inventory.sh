#!/bin/bash
echo "=== inventory $(date -u +%FT%TZ) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "kernel=$(uname -r) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|total_memory|free_memory|nr_cpus"
rpm -q qubes-release qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-mgmt-salt-dom0 qubes-mgmt-salt-admin-tools qubes-core-admin-client qubes-core-dom0-linux salt dummy-psu-sender dummy-backlight-dom0 qubes-input-proxy-sender
cat /etc/qubes-release
echo "--- rpm -V formula package"; rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo "rpm -V rc=$?"
echo "--- qvm-ls"; qvm-ls --fields name,state,class,template,netvm,memory,maxmem,autostart 2>&1
echo "--- global prefs"; for p in updatevm default_netvm default_guivm default_template stats_interval clockvm management_dispvm; do echo "$p=$(qubes-prefs $p 2>&1)"; done
echo "--- salt tops"; ls -la /srv/salt/_tops/base/ /srv/pillar/_tops/base/ 2>&1
echo "--- pillar sys-gui.sls"; cat /srv/pillar/base/qvm/sys-gui.sls; echo
echo "--- policy.d"; ls -la /etc/qubes/policy.d/ /etc/qubes/policy.d/include/
for f in admin-global-rwx admin-global-ro admin-local-rwx admin-local-ro; do echo "--- include/$f"; cat /etc/qubes/policy.d/include/$f; done
echo "--- owners"; rpm -qf /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/90-admin-default.policy; rpm -qc qubes-core-dom0 | grep -E "policy.d"
echo "--- formula file"; sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja; ls -la /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
echo "--- 90-admin-default: services by include file"; for f in admin-global-rwx admin-global-ro admin-local-rwx admin-local-ro; do echo "$f: $(grep -c "include/$f\$" /etc/qubes/policy.d/90-admin-default.policy)"; done
echo "--- global rwx services"; grep "include/admin-global-rwx$" /etc/qubes/policy.d/90-admin-default.policy | awk '{print $2}' | tr '\n' ' '; echo
echo "--- global ro services"; grep "include/admin-global-ro$" /etc/qubes/policy.d/90-admin-default.policy | awk '{print $2}' | tr '\n' ' '; echo
echo "=== end ==="
