echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
loginctl list-sessions --no-legend
pgrep -a -f 'qrexec-policy-agent|qrexec-policy-daemon|xfce4-session|lightdm' | cut -c1-150
echo '--- visible windows'
sudo -u user env DISPLAY=:0 timeout 10 xdotool search --onlyvisible --name . 2>/dev/null | while read w; do sudo -u user env DISPLAY=:0 timeout 5 xdotool getwindowname $w; done | sort | uniq -c | head -20
echo '--- sys-whonix service files'
qvm-run -p --no-autostart -u root sys-whonix 'for s in whonix.NewStatus sdwdate-gui.Connect sdwdate.Connect; do echo "## $s"; ls -la /etc/qubes-rpc/$s /usr/local/etc/qubes-rpc/$s 2>&1; f=$(readlink -f /etc/qubes-rpc/$s 2>/dev/null); [ -f "$f" ] && head -40 "$f"; done; grep -r -l -E "whonix.NewStatus|sdwdate-gui.Connect" /etc/qubes/rpc-config 2>/dev/null' 2>&1 | head -120
