#!/bin/bash
# Lab A (Local-QubesOS): install the documented qubesair.SSHProxy transport in the relay qube.
# usage: setup-a-ssh.sh '<host public key of the remote relay>'
set -u
HOSTKEY=${1:?remote relay host key}
cd /root/adv20/run
qvm-run -q -u root -p --no-gui a20-relay "cat > /usr/local/etc/qubes-rpc/qubesair.SSHProxy && chmod 755 /usr/local/etc/qubes-rpc/qubesair.SSHProxy" < qubesair.SSHProxy
cat > /root/adv20/files/ssh_config <<'EOS'
Host *
    HostName remote-relay
    HostKeyAlias remote-relay
    User user
    ProxyCommand socat - TCP:10.0.2.2:42022
    BatchMode yes
    StrictHostKeyChecking yes
EOS
qvm-run -q -p --no-gui a20-relay 'mkdir -p -m 700 ~/.ssh; [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519; cat > ~/.ssh/config; chmod 600 ~/.ssh/config' < /root/adv20/files/ssh_config
echo "remote-relay $HOSTKEY" | qvm-run -q -p --no-gui a20-relay 'cat > ~/.ssh/known_hosts; chmod 600 ~/.ssh/known_hosts'
echo "--- relay qube: transport script matches the documentation's script"
qvm-run -q -p --no-gui a20-relay 'cat /usr/local/etc/qubes-rpc/qubesair.SSHProxy' < /dev/null | diff - qubesair.SSHProxy && echo identical
echo "--- relay qube: QubesDB /remote entries"
qvm-run -q -p --no-gui a20-relay 'for r in air-vault air-drop a20-vault-remote a20-drop-remote; do echo "/remote/$r = $(qubesdb-read /remote/$r 2>&1)"; done' < /dev/null
echo "CLIENTKEY $(qvm-run -q -p --no-gui a20-relay 'cat ~/.ssh/id_ed25519.pub' < /dev/null)"
