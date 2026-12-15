U="sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority"
timeout 5 $U xset r off; timeout 5 $U xset q | grep -i 'auto repeat'
n=$(timeout 5 $U xwininfo -root -tree 2>/dev/null | grep -c 'Operation execution'); echo "dialog windows now: $n"
cat /root/adv20/logs/A5-filecopy-ask-baseline.out 2>/dev/null
pgrep -af 'qvm-run.*qvm-copy' | cut -c1-120
cat /proc/loadavg
