#!/bin/sh
need=${1:-16}
cpus=$(nproc)
max_labs=${MAX_LABS:-$((cpus / 6))}
load_max=${LOAD_MAX:-$((cpus * 3 / 4))}
if [ "$cpus" -ge 16 ]; then reserve=${RESERVE_GB:-20}; else reserve=${RESERVE_GB:-6}; fi
labs=$(pgrep -a -f '^qemu-system-x86_64 -name qubes-' | grep -c -v -E -- '-name qubes-lab[0-9]+ ')
load=$(cut -d' ' -f1 /proc/loadavg)
mem=$(awk '/MemAvailable/{print int($2/1048576)}' /proc/meminfo)
load_int=${load%.*}
why=""
[ "$labs" -ge "$max_labs" ] && why="$why private_labs>=$max_labs"
[ "$load_int" -ge "$load_max" ] && why="$why load>=$load_max"
[ $((mem - need)) -lt "$reserve" ] && why="$why mem_after<${reserve}G"
state="host=$(hostname -s) private_labs=$labs/$max_labs load=$load/$load_max mem_avail=${mem}G need=${need}G"
if [ -z "$why" ]; then
  echo "CAPACITY OK $state"
  exit 0
fi
echo "CAPACITY WAIT $state reason:$why"
exit 1
