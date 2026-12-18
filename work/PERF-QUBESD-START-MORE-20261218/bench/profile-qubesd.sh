#!/bin/bash
# Profile one qubesd start (run in dom0 as root): stop the service, run /usr/bin/qubesd under
# cProfile until the Admin API answers, stop it with SIGTERM, start the service again.
# Also times `import qubes.tools.qubesd` alone (5 runs). usage: profile-qubesd.sh <label> <outdir>
set -u
L=$1
O=$2
mkdir -p "$O"
P="$O/qubesd-$L.prof"
{
echo "== profile $L $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0)"
echo "qubes: $(qvm-ls --raw-list | wc -l), running: $(qvm-ls --running --raw-list | wc -l)"
for i in 1 2 3 4 5; do
    /usr/bin/time -f "import qubes.tools.qubesd: %e s" python3 -c "import qubes.tools.qubesd" 2>&1
done
systemctl stop qubesd
t0=$(date +%s%N)
LC_ALL=C.UTF-8 python3 -m cProfile -o "$P" /usr/bin/qubesd > "$O/qubesd-$L.stdout" 2>&1 &
pid=$!
until qvm-ls --raw-list > /dev/null 2>&1; do sleep 0.02; done
t1=$(date +%s%N)
echo "start under cProfile until qvm-ls answers: $(( (t1 - t0) / 1000000 )) ms"
sleep 3
kill -TERM "$pid"
wait "$pid"
systemctl start qubesd
until qvm-ls --raw-list > /dev/null 2>&1; do sleep 0.2; done
python3 - "$P" <<'PY'
import pstats, sys
s = pstats.Stats(sys.argv[1])
s.sort_stats("cumulative").print_stats(45)
s.sort_stats("tottime").print_stats(30)
PY
} 2>&1 | tee "$O/profile-$L.txt"
