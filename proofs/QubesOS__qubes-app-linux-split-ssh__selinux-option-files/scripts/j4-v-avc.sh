# runs in the vault as root
echo "\$ journalctl -b | grep AVC | grep start-agent"; journalctl -b --no-pager 2>/dev/null | grep "AVC" | grep "start-agent" | sed 's/^.*AVC/AVC/' | sort | uniq -c
echo "\$ ausearch -m avc -ts boot -c start-agent"; ausearch -m avc -ts boot -c start-agent 2>&1 | grep -E "denied|no matches|error" | sed 's/^.*avc:/avc:/' | sort | uniq -c
