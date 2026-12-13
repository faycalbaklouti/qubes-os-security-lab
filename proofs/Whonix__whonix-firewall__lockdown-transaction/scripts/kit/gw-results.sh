#!/bin/bash
# usage: gw-results.sh TRIAL
T=$1
touch /run/u15/out/stop-$T; sleep 1
systemctl stop u15mon 2>/dev/null
echo "--- nft ruleset events during the failed restart (epoch seconds, from 'nft monitor'):"
grep -E "^[0-9.]+ (delete table inet (nat|filter)|add table inet (nat|filter)|add chain inet filter (input|forward|output) |delete table ip6 nat|add table ip6 nat)" /run/u15/out/mon-$T.log | cut -c1-150
python3 - /run/u15/out/mon-$T.log <<'PY'
import sys
d = o = None
dgen = ogen = None
gen = 0
for l in open(sys.argv[1]):
    t, rest = l.split(" ", 1)
    if "new generation" in rest:
        gen += 1          # 'nft monitor' prints this line after the events of each transaction
        continue
    if rest.startswith("delete table inet filter"):
        d, dgen = float(t), gen
    if rest.startswith("add chain inet filter output") and d is not None and o is None:
        o, ogen = float(t), gen
if d is None or o is None:
    print("no 'delete table inet filter' ... 'add chain inet filter output' events seen")
elif dgen == ogen:
    print("'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter")
else:
    print("window with no output filter: %.1f ms (delete table inet filter -> add chain inet filter output, %d transactions apart)" % ((o - d) * 1000, ogen - dgen))
PY
echo "--- generations (one per nft transaction) during the restart: $(grep -c 'new generation' /run/u15/out/mon-$T.log)"
grep 'new generation' /run/u15/out/mon-$T.log | cut -c1-80
echo "--- workstation probes that arrived on the gateway's vif:"; cat /run/u15/out/vif-$T.json 2>/dev/null; echo
echo "--- ruleset now:"; nft list ruleset | grep -E "^table|hook"
echo "inet filter rules: $(nft list table inet filter | grep -c -E 'accept|reject|drop;|counter')"
