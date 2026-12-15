#!/bin/bash
set -u
LAB=rcms
DIR=/srv/e2e/$LAB
VM=$DIR/vm
mkdir -p "$VM"
LOG=$DIR/lab-boot.log
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null && [ -f "$DIR/LAB_READY" ]; then
  echo "LAB_READY already ($(cat "$DIR/LAB_READY"))"
  exit 0
fi
{
  echo "START $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) load=$(cut -d' ' -f1-3 /proc/loadavg)"
  cap=$(sh /srv/e2e/scripts/lab-capacity.sh 16)
  echo "$cap"
} >> "$LOG" 2>&1
case "$cap" in
  "CAPACITY OK"*) ;;
  *) echo "NOT_BOOTING $cap"; exit 3 ;;
esac
{
  [ -f "$VM/$LAB.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VM/$LAB.qcow2"
  LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh "$LAB" || { echo BOOT_FAILED; exit 4; }
  PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
  python3 /srv/e2e/scripts/dom0-exec.py "$VM/hvc1.sock" "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
  cat > "$DIR/ssh_config" <<EOF
Host dom0-master
    HostName dom0
    User root
    IdentityFile /srv/e2e/lab1/vm/mux/id_ed25519
    IdentitiesOnly yes
    UserKnownHostsFile /dev/null
    StrictHostKeyChecking no
    ProxyCommand /srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock
    ControlMaster yes
    ControlPath $VM/dom0.cm
    ControlPersist yes
    ServerAliveInterval 30
    ServerAliveCountMax 10
    ConnectTimeout 300
    BatchMode yes
    LogLevel ERROR

Host dom0
    HostName dom0
    User root
    ControlMaster no
    ControlPath $VM/dom0.cm
    BatchMode yes
    LogLevel ERROR
EOF
  ssh -F "$DIR/ssh_config" -f -N dom0-master
  sleep 2
  id=$(ssh -F "$DIR/ssh_config" dom0 'echo dom0_hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)')
  echo "$id"
  case "$id" in dom0_hostname=*) echo "$id" > "$DIR/LAB_READY"; echo LAB_READY ;; *) echo SSH_FAILED; exit 5 ;; esac
} >> "$LOG" 2>&1
tail -n 12 "$LOG"
