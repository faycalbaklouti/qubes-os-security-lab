set -u
echo "== $(date -u +%FT%TZ) start a user session in dom0 for the integration tests (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
getent group autologin >/dev/null || groupadd -r autologin
gpasswd -a user autologin >/dev/null
mkdir -p /etc/lightdm/lightdm.conf.d
printf '[Seat:*]\nautologin-user=user\nautologin-user-timeout=0\n' > /etc/lightdm/lightdm.conf.d/50-test-autologin.conf
systemctl restart lightdm
for i in $(seq 40); do pgrep -u user -f xfce4-session >/dev/null && break; sleep 2; done
sleep 10
loginctl list-sessions --no-legend | grep -E 'user|lightdm' | head -4
pgrep -u user -af 'xfce4-session|qvm-start-daemon' | cut -c1-110 | head -4
echo "guid processes: $(pgrep -fc qubes-guid)"
