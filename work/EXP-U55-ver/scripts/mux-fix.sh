set -e
D=/srv/e2e/u55v/vm/mux
pkill -f "ssh -F /srv/e2e/u55v/vm/mux/ssh_config dom0 cat /proc" || true
cp /srv/e2e/lab1/vm/mux/known_hosts $D/known_hosts
diff <(grep -v -E "HostKeyAlias|UserKnownHostsFile|IdentityFile|ProxyCommand|ControlPath" /srv/e2e/lab1/vm/mux/ssh_config) <(grep -v -E "HostKeyAlias|UserKnownHostsFile|IdentityFile|ProxyCommand|ControlPath" $D/ssh_config) && echo SSH_CONFIG_SAME_SHAPE
systemctl --user restart dom0-mux@u55v
sleep 10
systemctl --user is-active dom0-mux@u55v
tail -3 $D/master.log
timeout 120 ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; hostname; uptime; rpm -q xen-hypervisor xen-libs xen-hvm-stubdom-linux qubes-core-dom0 libvirt-daemon-driver-libxl; uname -r; rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN; xl info | grep -E "^(xen_version|xen_extra|xen_changeset|virt_caps|xen_commandline|nr_cpus)"; ls -la /boot/ | grep -i xen; lspci -nn | grep -E "^00:1[01]"; qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE,TEMPLATE,VCPUS 2>&1 | head -30; qvm-pci list 2>&1 | head -20'
