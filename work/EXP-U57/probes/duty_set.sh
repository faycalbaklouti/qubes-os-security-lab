#!/bin/bash
# usage: duty_set.sh <tag>   (duty-cycled receiver: 100 blocks then sleep, two duty levels)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
bash "$D/run_freq.sh" "$t-duty9-200a" 2 8 200 "$PRE$PAY" 21000 100 900
bash "$D/run_freq.sh" "$t-duty9-200b" 2 8 200 "$PRE$PAY" 21000 100 900
bash "$D/run_freq.sh" "$t-duty2-200" 2 8 200 "$PRE$PAY" 21000 100 4000
