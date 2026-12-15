. /root/adv20/run/poc-lib.sh
for q in a20-vault a20-drop; do qvm-run -q --no-gui $q 'rm -rf /home/user/QubesIncoming' < /dev/null; done
mark arm3-reverted-G1-filecopy-named-remotevm
rm -f /root/adv20/logs/arm3-reverted-G1-filecopy-named-remotevm.out
( setsid nohup bash -c 'qvm-run -q -p --no-gui a20-work "qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt; echo exit code \$?" < /dev/null > /root/adv20/logs/arm3-reverted-G1-filecopy-named-remotevm.out 2>&1' > /dev/null 2>&1 < /dev/null & )
for i in $(seq 1 40); do
  n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution')
  [ "$n" -gt 0 ] && break; sleep 1
done
echo "dialog windows: $n after $i s"; sleep 2
