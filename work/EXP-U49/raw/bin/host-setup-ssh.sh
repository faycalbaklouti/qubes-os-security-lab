#!/bin/bash
set -euo pipefail
LAB=u49; VM=/srv/e2e/$LAB/vm; D=$VM/mux
mkdir -p -m 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C exp-u49-lab -f $D/id_ed25519
PUB=$(cat $D/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $LAB "grep -q exp-u49-lab /root/.ssh/authorized_keys || echo '$PUB' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; grep -c . /root/.ssh/authorized_keys" 60
cat > $D/ssh_config <<EOF
Host dom0-master
    HostName dom0
    HostKeyAlias u49-dom0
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
cat > /srv/e2e/$LAB/bin/master-up.sh <<'EOF'
#!/bin/bash
D=/srv/e2e/u49/vm/mux
if [ -S $D/dom0.cm ] && ssh -F $D/ssh_config -S $D/dom0.cm -O check dom0-master 2>/dev/null; then echo MASTER_ALREADY_UP; exit 0; fi
rm -f $D/dom0.cm
ssh -F $D/ssh_config -o ControlMaster=yes -o ControlPersist=yes -N -f dom0-master
for i in $(seq 1 30); do
  ssh -F $D/ssh_config -S $D/dom0.cm -O check dom0-master 2>/dev/null && { echo MASTER_UP; exit 0; }
  sleep 1
done
echo MASTER_FAILED; exit 1
EOF
cat > /srv/e2e/$LAB/bin/d0 <<'EOF'
#!/bin/bash
D=/srv/e2e/u49/vm/mux
script=${1:?script file}; shift
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "bash -s -- $*" < "$script"
EOF
cat > /srv/e2e/$LAB/bin/d0put <<'EOF'
#!/bin/bash
D=/srv/e2e/u49/vm/mux
src=${1:?local file}; dst=${2:?dom0 path}
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "cat > '$dst'" < "$src"
EOF
cat > /srv/e2e/$LAB/bin/d0get <<'EOF'
#!/bin/bash
D=/srv/e2e/u49/vm/mux
src=${1:?dom0 path}; dst=${2:?local file}
exec ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master "cat '$src'" > "$dst"
EOF
chmod +x /srv/e2e/$LAB/bin/master-up.sh /srv/e2e/$LAB/bin/d0 /srv/e2e/$LAB/bin/d0put /srv/e2e/$LAB/bin/d0get
/srv/e2e/$LAB/bin/master-up.sh
mkdir -p /srv/e2e/$LAB/run
printf 'hostname; cat /proc/sys/kernel/random/boot_id; id -un\n' > /srv/e2e/$LAB/run/t.sh
/srv/e2e/$LAB/bin/d0 /srv/e2e/$LAB/run/t.sh
