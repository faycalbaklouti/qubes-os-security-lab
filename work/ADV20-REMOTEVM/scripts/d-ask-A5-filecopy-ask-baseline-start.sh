mkdir -p /root/adv20/logs
export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
mark A5-filecopy-ask-baseline
( setsid nohup bash -c 'qvm-run -q -p --no-gui a20-work "qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt; echo exit code \$?" < /dev/null > /root/adv20/logs/A5-filecopy-ask-baseline.out 2>&1' > /dev/null 2>&1 < /dev/null & )
for i in $(seq 1 30); do
  n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 xwininfo -root -tree 2>/dev/null | grep -c 'Operation execution')
  [ "$n" -gt 0 ] && break; sleep 1
done
echo "dialog windows: $n after $i s"; sleep 2
