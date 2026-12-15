# EXP-U27 dom0 test library (source it). Lab u27, aws3. All times UTC.
L=/root/completion-20261212/EXP-U27; T=$L/tools; R=$L/runs; mkdir -p $R
UP=e2e-u27-up
ts() { date -u +%FT%T.%3NZ; }
newtest() { TEST="$1"; D=$R/$TEST; mkdir -p $D; : > $D/events.log
  echo "test=$TEST start=$(ts) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)" >> $D/events.log; }
ev() { echo "$(date +%s.%3N) $(ts) EVENT $*" | tee -a $D/events.log; }
qr() { timeout 90 qvm-run -p -u root "$@" </dev/null; }
push() { local q=$1 f=$2 b; b=$(basename $f); timeout 90 qvm-run -p -u root $q "mkdir -p /root/u27 && cat > /root/u27/$b && chmod +x /root/u27/$b" < $f; }
sniff_start() { push $UP $T/sniff.py; qr $UP "mkdir -p /root/u27/cap; setsid nohup python3 /root/u27/sniff.py /root/u27/cap $TEST >/dev/null 2>&1 & echo sniff-started"; }
sniff_stop() { qr $UP "pkill -TERM -f 'sniff.py /root/u27/cap'; sleep 1; pkill -9 -f 'sniff.py /root/u27/cap'; true"
  qr $UP "cat /root/u27/cap/$TEST.log" > $D/sniff.log; qr $UP "cat /root/u27/cap/$TEST.pcap" > $D/upstream-vif.pcap; }
probe_start() { local q=$1 dur=$2; [ -n "$dur" ] || dur=120; push $q $T/probe.py; qr $q "setsid nohup python3 /root/u27/probe.py $q 100 $dur /root/u27/probe-$TEST.log >/dev/null 2>&1 & echo probe-started-$q"; }
probe_stop() { local q=$1; qr $q "pkill -f 'probe.py $q' ; true"; qr $q "cat /root/u27/probe-$TEST.log" > $D/probe-$q.log 2>/dev/null; }
nftdump() { local q=$1 tag=$2; qr $q "nft list ruleset" > $D/nft-$q-$tag.txt 2>&1; }
fwlist() { local c=$1 tag=$2; qvm-firewall $c list > $D/qvm-firewall-$c-$tag.txt 2>&1; }
qdbfw() { local n=$1 tag=$2; qr $n "qubesdb-multiread /qubes-firewall/ ; echo ---; qubesdb-read /connected-ips" > $D/qdb-$n-$tag.txt 2>&1; }
summ() { python3 $T/analyze.py $D | tee $D/summary.txt; }
# appended by attempt 2: per-test timeline in addition to the old summary
summ() { python3 $T/analyze.py $D > $D/summary.txt 2>&1; python3 $T/timeline.py $D | tee $D/timeline.txt; }
