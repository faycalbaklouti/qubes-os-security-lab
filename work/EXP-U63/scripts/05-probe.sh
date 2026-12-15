echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
pgrep -a -f 'qrexec-policy-agent|xfce4-session' | cut -c1-150
loginctl list-sessions --no-legend
qvm-run -p --no-autostart -u root sys-whonix 'find / -xdev \( -name "whonix.NewStatus*" -o -name "sdwdate*Connect*" -o -name "whonix.SdwdateStatus*" \) 2>/dev/null | head; ls /etc/qubes-rpc | head -50' 2>&1 | head -80
