#!/bin/bash
# Log every change of Tor Browser's profile files (name, size, change time)
# for 70 s, to show when the browser writes them and when the kit deletes them.
d=/home/user/.tb/tor-browser/Browser/Downloads
end=$((SECONDS + 70))
prev=
while [ $SECONDS -lt $end ]; do
  cur=$(stat -c '%n %s %Y' "$d"/profile_* 2>/dev/null)
  [ "$cur" != "$prev" ] && echo "$(date +%s.%N) ${cur:-none}"
  prev=$cur
  sleep 0.1
done
echo "$(date +%s.%N) watch end"
