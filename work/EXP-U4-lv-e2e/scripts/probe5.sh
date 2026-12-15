who
ps -eo pid,etime,args | grep -E "ssh|bash|python" | grep -v -E "qubesd|grep|sshd: |agetty" | head -20
qvm-ls --raw-data --fields NAME,STATE,VIRT_MODE | grep -v Halted
journalctl --since "-20min" --no-pager -o cat _COMM=qvm-prefs | tail
grep -n "virt_mode" /var/log/qubes/qubes.log 2>/dev/null | tail -5
