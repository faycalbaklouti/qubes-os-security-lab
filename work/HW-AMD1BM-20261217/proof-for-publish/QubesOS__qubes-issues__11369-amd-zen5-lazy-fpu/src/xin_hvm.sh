#!/bin/bash
. <lab>/recheck/lib.sh
t=${1:?arm-tag}
P=4
qvm-shutdown --wait "$A" "$B"
qvm-prefs "$A" virt_mode hvm
qvm-prefs "$B" virt_mode hvm
qvm-start "$A" "$B"
qvm-run -p "$A" true; qvm-run -p "$B" true
bash "$D/run_xin.sh" "$t-hvm-xin-covert-50" $P 50 avx2 sleep "$PRE$PAY" 8000
bash "$D/run_xin.sh" "$t-hvm-xin-covert-20-int" $P 20 avx2 int "$PRE$PAY" 5000
bash "$D/run_xin.sh" "$t-hvm-xin-passive-avx2" $P 200 avx2 sleep "$PASSIVE" 7000
bash "$D/run_xin.sh" "$t-hvm-xin-passive-sha512" $P 200 sha512 sleep "$PASSIVE" 7000
qvm-shutdown --wait "$A" "$B"
qvm-prefs "$A" virt_mode pvh
qvm-prefs "$B" virt_mode pvh
qvm-start "$A" "$B"
