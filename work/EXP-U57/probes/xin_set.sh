#!/bin/bash
# usage: xin_set.sh <arm-tag>   (same runs in every arm: covert 50/20/10/5 ms, passive AVX2 and SHA-512)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
P=4
bash "$D/run_xin.sh" "$t-xin-covert-50" $P 50 avx2 sleep "$PRE$PAY" 8000
bash "$D/run_xin.sh" "$t-xin-covert-20" $P 20 avx2 sleep "$PRE$PAY" 5000
bash "$D/run_xin.sh" "$t-xin-covert-10" $P 10 avx2 sleep "$PRE$PAY" 4000
bash "$D/run_xin.sh" "$t-xin-covert-5" $P 5 avx2 sleep "$PRE$PAY" 3000
bash "$D/run_xin.sh" "$t-xin-covert-50-int" $P 50 avx2 int "$PRE$PAY" 8000
bash "$D/run_xin.sh" "$t-xin-passive-avx2" $P 200 avx2 sleep "$PASSIVE" 7000
bash "$D/run_xin.sh" "$t-xin-passive-sha512" $P 200 sha512 sleep "$PASSIVE" 7000
