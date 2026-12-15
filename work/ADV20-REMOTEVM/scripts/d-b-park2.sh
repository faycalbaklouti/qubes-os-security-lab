qvm-run -q -u root --no-gui air-relay 'pkill -x socat; setsid nohup /usr/local/bin/adv20-park > /dev/null 2>&1 < /dev/null &' < /dev/null
sleep 5
qvm-run -q -p --no-gui air-relay 'pgrep -a socat; pgrep -a adv20-park' < /dev/null
