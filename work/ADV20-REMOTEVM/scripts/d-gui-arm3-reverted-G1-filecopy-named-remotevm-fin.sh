for i in $(seq 1 100); do grep -q 'exit code' /root/adv20/logs/arm3-reverted-G1-filecopy-named-remotevm.out 2>/dev/null && break; sleep 1; done
sleep 1
bash /root/adv20/run/gui-evidence.sh arm3-reverted arm3-reverted-G1-filecopy-named-remotevm a20-work "a20-drop-remote" yes qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt
n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "WARNING: dialog still open"; true
