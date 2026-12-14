#!/bin/bash
state=ok
room_since=0
while true; do
  avail=$(awk '/^MemAvailable/{print int($2/1024)}' /proc/meminfo)
  swapfree=$(awk '/^SwapFree/{print int($2/1024)}' /proc/meminfo)
  full10=$(awk '/^full/{for(i=1;i<=NF;i++) if($i ~ /^avg10=/){split($i,a,"="); print int(a[2])}}' /proc/pressure/memory)
  some60=$(awk '/^some/{for(i=1;i<=NF;i++) if($i ~ /^avg60=/){split($i,a,"="); print int(a[2])}}' /proc/pressure/memory)
  now=$(date -u +%FT%TZ)
  if { [ "$avail" -lt 300 ] && [ "$swapfree" -lt 1200 ]; } || [ "$full10" -gt 30 ]; then
    if [ "$state" != crit ]; then
      echo "MEMCRIT avail=${avail}MB swapfree=${swapfree}MB psi_full10=${full10} $now"
      state=crit
    fi
    room_since=0
  elif [ "$avail" -gt 650 ] && [ "$swapfree" -gt 2200 ] && [ "$some60" -lt 10 ]; then
    [ "$room_since" -eq 0 ] && room_since=$(date +%s)
    if [ "$state" = crit ] && [ $(( $(date +%s) - room_since )) -ge 180 ]; then
      echo "MEMROOM avail=${avail}MB swapfree=${swapfree}MB psi_some60=${some60} $now"
      state=ok
    fi
  else
    room_since=0
  fi
  sleep 15
done
