grep -n -a 'not allowed to send dom0 updates' /var/log/qubes/qrexec.a20-relay.log | tail -n 4
journalctl -b --no-pager -o short-iso | grep -a 'not allowed to send dom0 updates' | tail -n 3 | cut -c1-200
{
  echo
  echo "== what dom0 logged for the two calls (/var/log/qubes/qrexec.a20-relay.log)"
  grep -a -n -E 'not allowed to send dom0 updates|qubes.ReceiveUpdates' /var/log/qubes/qrexec.a20-relay.log | tail -n 8 | cut -c1-220 | sed 's/^/  /'
} > /root/adv20/logs/other-findings/part-b-updatevm.dom0-log.txt
cat /root/adv20/logs/other-findings/part-b-updatevm.dom0-log.txt
tail -n 12 /var/log/qubes/qrexec.a20-relay.log | cut -c1-200