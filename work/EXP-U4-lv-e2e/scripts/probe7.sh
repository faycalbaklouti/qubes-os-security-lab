ls -la /var/log/libvirt/ | grep -i asan
journalctl -u virtxend --since "17:10" --no-pager -o cat | tail -20
P=$(systemctl show -p MainPID --value virtxend)
tr '\0' '\n' < /proc/$P/environ | grep -E "ASAN|PRELOAD"
grep -E "Hostdev|hostdev" /proc/$P/maps | head -2
