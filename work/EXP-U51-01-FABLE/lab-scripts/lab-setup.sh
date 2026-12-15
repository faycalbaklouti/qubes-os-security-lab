#!/bin/bash
set -u
LAB=u51f; DIR=/srv/e2e/$LAB; VM=$DIR/vm
[ -f $DIR/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C "lane-u51f" -f $DIR/id_ed25519
PUB=$(cat $DIR/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && grep -q lane-u51f /root/.ssh/authorized_keys 2>/dev/null || echo '$PUB' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; systemctl start sshd; systemctl is-active sshd; hostname; cat /proc/sys/kernel/random/boot_id" 90
cat > $DIR/d0.sh <<'EOF'
#!/bin/bash
VM=/srv/e2e/u51f/vm
exec flock -w 1200 $VM/dom0-ssh.lock ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ServerAliveInterval=15 -i /srv/e2e/u51f/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock" root@dom0 "$@"
EOF
chmod +x $DIR/d0.sh
$DIR/d0.sh 'echo SSH_OK; hostname; cat /proc/sys/kernel/random/boot_id; mkdir -p /root/u51f'
