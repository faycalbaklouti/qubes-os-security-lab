set -e
L=u55v
D=/srv/e2e/$L/vm/mux; mkdir -p $D; chmod 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "$(hostname)-$L-mux" -f $D/id_ed25519
sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/scripts/r44dev/ssh_config.u34 > $D/ssh_config
cp /srv/e2e/scripts/r44dev/known_hosts $D/known_hosts
/srv/e2e/scripts/dom0-exec-locked.sh $L "echo '$(cat $D/id_ed25519.pub)' >> /root/.ssh/authorized_keys" 60
systemctl --user start dom0-mux@$L
sleep 8
systemctl --user is-active dom0-mux@$L
ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; hostname; uptime; rpm -q xen-hypervisor xen-libs xen-hvm-stubdom-linux qubes-core-dom0 libvirt-daemon-driver-libxl kernel; rpm -V xen-hypervisor && echo RPM_V_XEN_HYPERVISOR_CLEAN; xl info | grep -E "^(xen_version|xen_extra|xen_changeset|virt_caps|xen_commandline|nr_cpus)"; ls -la /boot/xen*; qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE,TEMPLATE | head -30; lspci -nn | grep -E "^00:1[01]"; qvm-pci list 2>&1 | head -20'
