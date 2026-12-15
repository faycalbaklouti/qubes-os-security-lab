#!/bin/bash
d="$(mktemp -d)"; cd "$d"
run() { printf '$ %s\n' "$1"; bash -c "$1"; }
G='https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-anaconda-addon'
export G
echo "# $(date -u +%FT%TZ)"
run 'curl -s "$G/pipelines/3190551200" | jq -r "[.ref, .sha, .status, .finished_at] | @tsv"'
run 'curl -s "$G/repository/commits/52cb49a86366e6e6182bfa4e10e2fa5fbffc9fa8" | jq -r ".parent_ids | join(\" \")"'
run 'curl -s "$G/pipelines/3190551200/jobs" | jq -r ".[] | [.id, .name, .status, .finished_at] | @tsv"'
run 'for j in 18916176783 18916176784 18916176785 18916176786; do curl -sL "https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/$j/raw" > $j.log; echo "$j $(wc -c < $j.log) bytes, end of log: $(tail -c 100 $j.log | tr -d "\r" | sed "s/\x1b\[[0-9;]*m//g" | grep -o "Job succeeded")"; done'
cd / && rm -rf "$d"
