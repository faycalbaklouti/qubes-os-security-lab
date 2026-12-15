#!/bin/bash
set -e
LAB=w2d
DIR=/srv/e2e/$LAB; VM=$DIR/vm
mkdir -p $VM
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
LAB_SMP=6 LAB_MEM=12288 /srv/e2e/scripts/boot-lab.sh $LAB
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
cat > $DIR/dom0-ssh.sh <<'EOS'
#!/bin/bash
exec ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py /srv/e2e/w2d/vm/dom0-ssh.sock" root@dom0 "$@"
EOS
chmod +x $DIR/dom0-ssh.sh
echo LAB-BOOTED
$DIR/dom0-ssh.sh 'hostname; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0 qubes-core-admin-client; xl info free_memory'
