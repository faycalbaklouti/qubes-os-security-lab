#!/bin/bash
# inside the GUI qube: wait (bounded) for x11vnc to listen on 5900
for i in $(seq 120); do
  if ss -Hltn 'sport = :5900' | grep -q .; then echo "x11vnc listening on port 5900 (${i} s after qvm-start returned)"; exit 0; fi
  sleep 1
done
echo "x11vnc NOT listening 120 s after qvm-start"; systemctl status lightdm --no-pager | tail -20; exit 1
