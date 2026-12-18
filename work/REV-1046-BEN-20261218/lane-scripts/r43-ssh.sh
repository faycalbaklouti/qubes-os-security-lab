#!/bin/bash
set -u
M=/srv/e2e/REV-1046-BEN-20261218/r43/vm/mux
cat > $M/ssh_config <<EOF
Host dom0
  HostName r43-dom0
  User root
  IdentityFile $M/id_ed25519
  IdentitiesOnly yes
  UserKnownHostsFile $M/known_hosts
  StrictHostKeyChecking accept-new
  ProxyCommand socat - UNIX-CONNECT:/srv/e2e/REV-1046-BEN-20261218/r43/vm/dom0-ssh.sock
  ControlMaster auto
  ControlPath $M/cm-%r
  ControlPersist 4h
  ServerAliveInterval 30
  ServerAliveCountMax 20
EOF
chmod 600 $M/ssh_config
timeout 40 ssh -F $M/ssh_config -o ConnectTimeout=30 dom0 'id; cat /proc/sys/kernel/random/boot_id; systemctl is-active lab-virtio-sshd serial-getty@hvc1; qvm-ls --raw-list 2>&1 | head -30; pgrep -af initial-setup | cut -c1-120'
echo ssh_exit=$?
