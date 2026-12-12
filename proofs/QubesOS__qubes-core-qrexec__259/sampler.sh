p=$(systemctl show -P MainPID qubes-qrexec-agent)
sleep 5
for i in 0 1 2 3; do
  echo "$(date +%s) $(awk '/ctxt_switches/{s+=$2} END{print s}' /proc/$p/task/$p/status)"
  [ $i -lt 3 ] && sleep 60
done > /run/l3ctx.log
