#!/bin/bash
set -euo pipefail

mkdir -p /srv/e2e/u65ver/vm/mux
chmod 700 /srv/e2e/u65ver/vm/mux
cp -a /srv/e2e/lab1/vm/mux/id_ed25519 /srv/e2e/lab1/vm/mux/id_ed25519.pub /srv/e2e/lab1/vm/mux/known_hosts /srv/e2e/u65ver/vm/mux/
sed 's|/srv/e2e/lab1/|/srv/e2e/u65ver/|g; s|proxy.sh lab1|proxy.sh u65ver|g' /srv/e2e/lab1/vm/mux/ssh_config > /srv/e2e/u65ver/vm/mux/ssh_config
chmod 600 /srv/e2e/u65ver/vm/mux/ssh_config

PUB=$(cat /srv/e2e/u65ver/vm/mux/id_ed25519.pub)

cat > /srv/e2e/u65ver/dom0_init.sh <<EOF
#!/bin/bash
set -eu
mkdir -p /root/completion-20261212/EXP-U65-ver /root/.ssh /etc/ssh/sshd_config.d
chmod 700 /root/.ssh
grep -qF '$PUB' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUB' >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
printf 'ListenAddress 127.0.0.1\nPermitRootLogin prohibit-password\n' > /etc/ssh/sshd_config.d/10-labmux.conf
systemctl enable --now sshd.service
for q in sys-net sys-firewall sys-usb sys-whonix; do
    qvm-prefs "\$q" qrexec_timeout 600 || true
done
qvm-shutdown --wait sys-whonix sys-usb || true
qvm-prefs sys-whonix autostart False || true
qvm-prefs sys-usb autostart False || true
qvm-run -p -u root sys-net 'ethtool -K eth0 sg off && mkdir -p /rw/config/rc.local.d && printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-sg.rc && chmod 755 /rw/config/rc.local.d/lab-sg.rc'
# Make sure dom0 sshd on virtio-serial or 127.0.0.1 works; check how dom0-ssh virtserialport runs sshd in base image
systemctl status qubes-lab-dom0-ssh.service 2>/dev/null | head -5 || systemctl list-units '*ssh*' --no-pager
qvm-run -p -u user sys-firewall 'curl -sI -o /dev/null -w "HTTPS_CODE=%{http_code}\n" https://yum.qubes-os.org/'
xl info | grep -E 'free_memory|total_memory'
echo DOM0_INIT_OK
EOF

B64=$(base64 -w0 /srv/e2e/u65ver/dom0_init.sh)
/srv/e2e/scripts/dom0-exec-locked.sh u65ver "echo $B64 | base64 -d > /root/dom0_init.sh && bash /root/dom0_init.sh" 300

systemctl --user start dom0-mux@u65ver
for i in $(seq 1 15); do
    if ssh -F /srv/e2e/u65ver/vm/mux/ssh_config dom0 'echo MUX_SSH_OK $(cat /proc/sys/kernel/random/boot_id)' 2>/dev/null; then
        break
    fi
    sleep 2
done
