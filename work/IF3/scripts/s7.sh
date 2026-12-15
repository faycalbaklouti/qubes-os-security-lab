set -u
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
ls /usr/share/xsessions/
mkdir -p /root/completion-20261212/IF3 /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-e2e-if3-autologin.conf <<'EOF'
# lab-only (lane IF3): autologin so GUI tests run in a real XFCE session; removed at cleanup
[Seat:*]
autologin-user=user
autologin-session=xfce
EOF
ls -la /etc/pam.d/ | grep -i lightdm
systemctl restart lightdm
sleep 25
loginctl list-sessions --no-legend
pgrep -a xfce4-session; pgrep -af "qui-|widget-wrapper|xfce4-panel" | cut -c1-150 | head
