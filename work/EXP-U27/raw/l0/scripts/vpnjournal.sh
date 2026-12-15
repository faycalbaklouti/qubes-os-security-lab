. /root/completion-20261212/EXP-U27/tools/lib.sh
qr e2e-u27-vpn "journalctl -b --no-pager | grep -iE 'vif18|vif-route|hotplug|xendriverdomain' | tail -n 25 | cut -c1-220; echo; nmcli -t device | head"
