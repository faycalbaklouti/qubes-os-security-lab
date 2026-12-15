#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212/CLOSE-11414/threads || exit 1
n=3; while [ -e raw-$n ]; do n=$((n+1)); done
python3 fetch_threads.py raw-$n > raw-$n.fetch.log 2>&1; echo "fetch rc=$? into raw-$n"
python3 -c "import json;m=json.load(open('raw-$n/fetch-meta.json'));print(m['fetched_at'],{k:v['http'] for k,v in m['status'].items()}, 'remaining', [v.get('remaining') for v in m['status'].values()][-1])"
echo "===== compare raw-1 -> raw-$n"; python3 compare_threads.py raw-1 raw-$n
echo "===== quotes in raw-$n"; python3 verify_quotes.py raw-$n
