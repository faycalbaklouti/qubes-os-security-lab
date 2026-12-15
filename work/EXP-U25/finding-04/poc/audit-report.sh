since=$(cat /root/u25/audit-armed-at 2>/dev/null)
echo "## audit records since ${since} (keys u25exec, u25dev)"
journalctl --since="${since:-today}" _TRANSPORT=audit --no-pager -o cat 2>/dev/null | grep -E 'key="u25(exec|dev)"' > /root/u25/audit-hits.txt
echo "records: $(wc -l < /root/u25/audit-hits.txt)"
echo "## u25dev: processes that opened a watched guest device"
grep 'key="u25dev"' /root/u25/audit-hits.txt | grep -oE 'comm="[^"]*" exe="[^"]*"' | sort | uniq -c
echo "## u25exec: watched binaries executed"
grep 'key="u25exec"' /root/u25/audit-hits.txt | grep -oE 'comm="[^"]*" exe="[^"]*"' | sort | uniq -c
echo "## PATH records for u25dev (device names)"
journalctl --since="${since:-today}" _TRANSPORT=audit --no-pager -o cat 2>/dev/null | grep -E 'type=PATH' | grep -oE 'name="/dev/[^"]*"' | sort | uniq -c | head
