xl list | awk '{print $1, $3}' | column -t
qvm-shutdown --wait --timeout 120 sys-firewall; qvm-shutdown --wait --timeout 120 sys-net
sleep 3; xl info | grep free_memory
rm -rf /root/adv20/logs/kit
( setsid nohup /root/adv20/run/kit-three-arms.sh > /dev/null 2>&1 < /dev/null & )
echo "kit restarted"