set -u
L=/root/completion-20261212/LABMUX; mkdir -p $L
exec > >(tee -a $L/setup.log) 2>&1
echo "== $(date -u) uptime: $(uptime)"
free -m
xl info | grep -E 'total_memory|free_memory|nr_cpus'
xl list | awk '{print $1,$3,$4,$6}' | column -t
for u in qubesd sshd lab-virtio-sshd qubes-qmemman; do echo "$u: $(systemctl is-active $u) $(systemctl is-enabled $u 2>&1)"; done
systemctl cat lab-virtio-sshd 2>/dev/null | grep -v '^#' | grep .
ls /etc/ssh/sshd_config.d/
journalctl -p err -n 15 --no-pager | cut -c1-200
ps -eo pid,etime,stat,cmd | grep -E 'sshd|dnf|dracut|grub2' | grep -v grep | cut -c1-150
# key for the AWS-side mux master
K="$MUXKEY"
mkdir -p /root/.ssh; chmod 700 /root/.ssh
grep -qF "$K" /root/.ssh/authorized_keys 2>/dev/null || echo "$K" >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
cat > /etc/ssh/sshd_config.d/10-labmux.conf <<'C'
# LABMUX 2026-12-12: lab dom0 shared access. sshd.service listens on loopback only;
# lanes reach it via direct-tcpip channels through one SSH master on the virtio-serial port.
ListenAddress 127.0.0.1
AllowTcpForwarding local
MaxSessions 64
MaxStartups 64:30:128
LoginGraceTime 600
C
restorecon -v /etc/ssh/sshd_config.d/10-labmux.conf 2>/dev/null
sshd -t && echo SSHD_CONFIG_OK
sshd -T 2>/dev/null | grep -E '^(listenaddress|allowtcpforwarding|maxsessions|maxstartups|logingracetime|permitrootlogin|disableforwarding|pubkeyauthentication) '
timeout 120 systemctl enable --now sshd.service 2>&1 | tail -2
sleep 2
if ! ss -ltn | grep -q '127.0.0.1:22 '; then echo 'sshd not listening, starting outside systemd'; setsid /usr/sbin/sshd </dev/null >/dev/null 2>&1; sleep 3; fi
ss -ltnp | grep ':22 '
echo DONE
