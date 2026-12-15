#!/bin/bash
# usage: xin_fast.sh <arm-tag>   (sender stays runnable in both slot types: covert 20/10/5 ms with integer-loop idle)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
P=4
bash "$D/run_xin.sh" "$t-xin-covert-20-int" $P 20 avx2 int "$PRE$PAY" 5000
bash "$D/run_xin.sh" "$t-xin-covert-10-int" $P 10 avx2 int "$PRE$PAY" 4000
bash "$D/run_xin.sh" "$t-xin-covert-5-int" $P 5 avx2 int "$PRE$PAY" 3000
bash "$D/run_xin.sh" "$t-xin-covert-5-int-b" $P 5 avx2 int "$PRE$PAY" 3000
