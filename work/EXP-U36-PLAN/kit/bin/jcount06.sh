s=$1
s1=$2
s2=$3
echo "S1 lines in the journal: $(journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s1)" | grep -c S1-BULK)"
echo "S2 lines in the journal: $(journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s2)" | grep -c S2-SLOW)"
journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s2)" | grep -o 'S2-SLOW-[0-9]*' | sed 's/S2-SLOW-//' | sort > /tmp/got06.txt
echo "missing S2 sequence numbers: $(seq -f '%04g' 0 149 | sort | comm -23 - /tmp/got06.txt | tr '\n' ' ' | head -c 800)"
echo "journald lines about suppressed messages:"
journalctl --since "@$s" --no-pager -o short-iso | grep -E 'Suppressed [0-9]+ messages' | tail -5
echo "unit fields of one entry per sender:"
journalctl --since "@$s" -o verbose SYSLOG_IDENTIFIER="qubes.Log($s1)" -n 1 | grep -E '_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)=|_UID='
journalctl --since "@$s" -o verbose SYSLOG_IDENTIFIER="qubes.Log($s2)" -n 1 | grep -E '_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)=|_UID=' || echo "(no entry from $s2 to inspect)"
