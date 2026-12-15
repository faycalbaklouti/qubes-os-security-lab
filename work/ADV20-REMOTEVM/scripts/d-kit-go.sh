( setsid nohup bash /root/adv20/run/kit-three-arms.sh > /dev/null 2>&1 < /dev/null & )
sleep 3; pgrep -af kit-three | cut -c1-80; echo started