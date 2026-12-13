#!/bin/bash
# Lab B (Remote-QubesOS), step 1: test service in the target qubes, sshd in the relay qube.
set -u
mkdir -p /root/adv20/files /root/adv20/logs
cd /root/adv20/files
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
tail -n 2 /root/adv20/setup-b.log
cat > test.Where <<'EOS'
#!/bin/sh
echo "ran-in=$(hostname) source-seen=$QREXEC_REMOTE_DOMAIN"
EOS
for q in air-vault air-drop; do
    qvm-run -q -u root -p --no-gui "$q" "mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/test.Where && chmod 755 /usr/local/etc/qubes-rpc/test.Where" < test.Where
done
qvm-run -q -u root -p --no-gui air-relay 'rpm -q openssh-server || dnf install -y openssh-server 2>&1 | tail -n 4' < /dev/null
qvm-run -q -u root -p --no-gui air-relay '
printf "LoginGraceTime 0\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nListenAddress 127.0.0.1\n" > /etc/ssh/sshd_config.d/10-adv20.conf
systemctl restart sshd; systemctl is-active sshd
ss -ltn | grep ":22 "
' < /dev/null
echo "HOSTKEY $(qvm-run -q -u root -p --no-gui air-relay 'cat /etc/ssh/ssh_host_ed25519_key.pub' < /dev/null)"
