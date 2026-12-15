#!/bin/bash
set -u
cd /srv/qubes-lab/runs/completion-20261212/EXP-U57/proof-for-publish/QubesOS__qubes-issues__11369-recheck || exit 1
echo "== folder"; ls; echo "files: $(find . -type f | wc -l)  logs: $(ls logs | wc -l)  src: $(ls src | wc -l)"; du -sh .
echo "== frequency, sleeping receiver (-d runs)"
python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta logs/b2-dnoturbo-d*.meta | sed 's/[.]meta$//') > /tmp/u57f-freq.txt 2>&1
for k in dstock dstock2 dperf ddes35 dnoturbo; do
  echo "$k: n=$(grep -c -- "-$k-" /tmp/u57f-freq.txt) values=$(grep -- "-$k-" /tmp/u57f-freq.txt | sed -E 's/.*decoded=([0-9]+)\/64.*/\1/' | sort -n | tr '\n' ' ')"
done
echo "per boot perf:"; grep -- "-dperf-" /tmp/u57f-freq.txt
echo "b2 default (hdc=no) runs:"; grep -E "^RUN b2-dstock" /tmp/u57f-freq.txt
echo "== frequency, busy receiver (-f runs)"
grep -H -o 'payload_correct=[0-9]*/64 .* delta_mhz=[-0-9.]*' logs/*-f{stock,perf,des35,stock2}.rx
echo "== FPU"
python3 src/decode.py --lines $(ls logs/{s0,b1,b4,b5}-xin-*.meta | sed 's/[.]meta$//') > /tmp/u57f-fpu.txt 2>&1
echo "eager on runs (s0,b5): n=$(grep -c -E '^RUN (s0|b5)-' /tmp/u57f-fpu.txt), with avx_reads=0: $(grep -E '^RUN (s0|b5)-' /tmp/u57f-fpu.txt | grep -c 'avx_reads=0/')"
python3 - <<'PY'
import re
tot=0;n=0
for l in open('/tmp/u57f-fpu.txt'):
    m=re.match(r'RUN (s0|b5)-\S+ .*avx_reads=(\d+)/(\d+)', l)
    if m: tot+=int(m.group(3)); n+=1; assert m.group(2)=='0'
print('eager-on reads total', tot, 'runs', n)
PY
echo "passive runs:"; grep passive /tmp/u57f-fpu.txt | grep -E '^RUN (b1|b4)'
echo "covert-50 runs:"; grep -E 'covert-50' /tmp/u57f-fpu.txt | grep -E '^RUN (b1|b4)'
echo "eager-off runs: $(grep -c -E '^RUN (b1|b4)-' /tmp/u57f-fpu.txt)"
grep -h -o 'xcr0=0x[0-9a-f]*' logs/{b1,b4}-xin-*.rx | sort | uniq -c
grep -H -o 'Support for HVM VMs: .*' logs/{s0,b1,b4,b5}-xin-covert-50.meta
echo "== cost"
python3 src/cost_summary.py logs/{s0,b5,b1,b3}-cost-hwp{stock,perf}.overhead | grep -E '^==|yield'
grep -H -o 'Other: .*' logs/{s0,b5,b1,b3}-cost-hwpstock.meta
echo "== setup facts in one meta"
sed -n '1,60p' logs/b5-dperf-d2.meta
rm -f /tmp/u57f-freq.txt /tmp/u57f-fpu.txt
