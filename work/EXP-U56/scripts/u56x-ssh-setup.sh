#!/bin/sh
set -eu
L=u56x
D=/srv/e2e/$L/vm/mux
mkdir -p $D
chmod 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "$(hostname)-$L-mux" -f $D/id_ed25519
sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/scripts/r44dev/ssh_config.u34 > $D/ssh_config
cp /srv/e2e/scripts/r44dev/known_hosts $D/known_hosts
/srv/e2e/scripts/dom0-exec-locked.sh $L "echo '$(cat $D/id_ed25519.pub)' >> /root/.ssh/authorized_keys" 60
systemctl --user start dom0-mux@$L
ssh -F $D/ssh_config dom0 'hostname; cat /proc/sys/kernel/random/boot_id; rpm -q xen-hypervisor; xl info | grep -E "^(xen_version|xen_extra|free_memory|nr_cpus)"; xl list | wc -l'
echo "L0 ksm_run $(cat /sys/kernel/mm/ksm/run)"
echo SSH-SETUP-DONE
