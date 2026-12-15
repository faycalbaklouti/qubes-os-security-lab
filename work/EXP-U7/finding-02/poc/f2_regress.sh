#!/bin/bash
# EXP-U7 finding-02 regression: with an unchanged template, is the waiting preloaded disposable still used?
D=e2e-u7-dvm
say() { echo "== $(date -u +%T) $*"; }
qvm-features $D preload-dispvm-max 1 </dev/null
for i in $(seq 1 60); do
  P=$(qvm-features $D preload-dispvm </dev/null 2>/dev/null)
  if [ -n "$P" ] && [ "$(qvm-features "$P" preload-dispvm-completed </dev/null 2>/dev/null)" = "1" ]; then break; fi
  sleep 2
done
say "waiting preloaded disposable: '$P' state=$(qvm-ls --raw-data --fields STATE "$P" </dev/null)"
say "features that differ between $P and $D: $(diff <(qvm-features "$P" </dev/null | tr -s ' ' | sort) <(qvm-features $D </dev/null | tr -s ' ' | sort) | grep '^[<>]' | tr '\n' ';')"
say "no change to the template; sleep 35; then request a disposable"
sleep 35
say "preload list now: '$(qvm-features $D preload-dispvm </dev/null)'"
s=$(date +%s%N)
OUT=$(qvm-run -p --no-gui --dispvm=$D 'hostname' </dev/null 2>&1)
e=$(date +%s%N)
say "disposable that answered: $OUT (waiting preload was $P) -> preload_used=$([ "$OUT" = "$P" ] && echo yes || echo no), request took $(( (e - s) / 1000000 )) ms"
qvm-features --unset $D preload-dispvm-max </dev/null
sleep 5
say "done"
