cat > /root/adv20/files/adv20-park <<'EOS'
#!/bin/sh
while true; do
    socat TCP:10.0.2.2:42023 TCP:127.0.0.1:22
    sleep 1
done
EOS
qvm-run -q -u root -p --no-gui air-relay 'cat > /usr/local/bin/adv20-park && chmod 755 /usr/local/bin/adv20-park' < /root/adv20/files/adv20-park
qvm-run -q -u root --no-gui air-relay 'pkill -x socat; pkill -f adv20-park; setsid nohup /usr/local/bin/adv20-park > /dev/null 2>&1 < /dev/null &' < /dev/null
sleep 4
qvm-run -q -p --no-gui air-relay 'pgrep -a socat; pgrep -af adv20-park | head -2' < /dev/null
cat /etc/qubes/policy.d/30-adv20.policy
