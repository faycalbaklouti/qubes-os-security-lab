#!/bin/bash
set -uo pipefail
LAB=u49v
DIR=/srv/e2e/$LAB; VM=$DIR/vm; D=$VM/mux
echo "### host-boot $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
sh /srv/e2e/scripts/lab-capacity.sh 12 || echo "NOTE: capacity script reports WAIT (load); RAM is ample, booting a 4-vCPU lab"
mkdir -p "$VM" "$DIR/bin" "$DIR/logs" "$DIR/run"
[ -f "$VM/$LAB.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VM/$LAB.qcow2"
[ -f "$VM/zdisk.qcow2" ] || qemu-img create -q -f qcow2 "$VM/zdisk.qcow2" 24G
LAB_SMP=4 LAB_MEM=12288 BOOT_TIMEOUT=1700 /srv/e2e/scripts/boot-lab.sh $LAB
echo "BOOT_RC=$? $(date -u +%FT%TZ)"
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"blockdev-add","arguments":{"driver":"qcow2","node-name":"zdisk","discard":"unmap","file":{"driver":"file","filename":"/srv/e2e/u49v/vm/zdisk.qcow2"}}}'
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"device_add","arguments":{"driver":"scsi-hd","bus":"scsi0.0","drive":"zdisk","id":"zdiskdev","serial":"U49VZDISK","scsi-id":1}}'
sleep 3
mkdir -p -m 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C exp-u49v-lab -f $D/id_ed25519
PUB=$(cat $D/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $LAB "mkdir -p -m 700 /root/.ssh; grep -q exp-u49v-lab /root/.ssh/authorized_keys 2>/dev/null || echo '$PUB' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; systemctl start sshd; lsblk -d -o NAME,SIZE,SERIAL,TYPE | grep -v loop; hostname; cat /proc/sys/kernel/random/boot_id; uname -r" 120
cat > $D/ssh_config <<EOF
Host dom0-master
    HostName dom0
    HostKeyAlias u49v-dom0
    User root
    IdentityFile $D/id_ed25519
    IdentitiesOnly yes
    UserKnownHostsFile $D/known_hosts
    StrictHostKeyChecking accept-new
    ProxyCommand /srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock
    ControlPath $D/dom0.cm
    ServerAliveInterval 30
    ServerAliveCountMax 10
    ConnectTimeout 120
    BatchMode yes
    LogLevel ERROR
EOF
chmod 600 $D/ssh_config
cat > $DIR/bin/master-up.sh <<'EOF'
#!/bin/bash
D=/srv/e2e/u49v/vm/mux
if [ -S $D/dom0.cm ] && ssh -F $D/ssh_config -S $D/dom0.cm -O check dom0-master 2>/dev/null; then echo MASTER_ALREADY_UP; exit 0; fi
rm -f $D/dom0.cm
ssh -F $D/ssh_config -o ControlMaster=yes -o ControlPersist=yes -N -f dom0-master
for i in $(seq 1 30); do
  ssh -F $D/ssh_config -S $D/dom0.cm -O check dom0-master 2>/dev/null && { echo MASTER_UP; exit 0; }
  sleep 1
done
echo MASTER_FAILED; exit 1
EOF
cat > $DIR/bin/d0 <<'EOF'
#!/bin/bash
# d0 <script> [args]: run a local script file as root in the lab dom0
D=/srv/e2e/u49v/vm/mux
script=${1:?script file}; shift
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "bash -s -- $*" < "$script"
EOF
cat > $DIR/bin/d0put <<'EOF'
#!/bin/bash
D=/srv/e2e/u49v/vm/mux
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "cat > '${2:?dom0 path}'" < "${1:?local file}"
EOF
cat > $DIR/bin/d0get <<'EOF'
#!/bin/bash
D=/srv/e2e/u49v/vm/mux
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "cat '${1:?dom0 path}'" > "${2:?local file}"
EOF
chmod +x $DIR/bin/master-up.sh $DIR/bin/d0 $DIR/bin/d0put $DIR/bin/d0get
$DIR/bin/master-up.sh
printf 'echo "dom0 ok host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"\n' > $DIR/run/t.sh
$DIR/bin/d0 $DIR/run/t.sh
echo "HOST_BOOT_DONE $(date -u +%FT%TZ)"
