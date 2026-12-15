#!/bin/bash
# usage: b2_set.sh <boot-tag>   (boot with cpufreq=hwp:verbose,hdc=no: duty arms, turbo-off arm, finder's pair)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
xl dmesg | grep -E 'HWP' > "$L/$t-hwp-dmesg.txt"
cat "$L/$t-hwp-dmesg.txt"
bash "$D/duty_arms.sh" "$t"
xenpm disable-turbo-mode 2>/dev/null
xenpm get-cpufreq-para 2 | grep -E 'turbo' > "$L/$t-turbo-off.txt"
bash "$D/run_freq.sh" "$t-dnoturbo-d9a" 2 8 200 "$PRE$PAY" 21000 100 900
bash "$D/run_freq.sh" "$t-dnoturbo-d9b" 2 8 200 "$PRE$PAY" 21000 100 900
bash "$D/run_freq.sh" "$t-dnoturbo-d2" 2 8 200 "$PRE$PAY" 21000 100 4000
xenpm enable-turbo-mode 2>/dev/null
xenpm get-cpufreq-para 2 | grep -E 'turbo' >> "$L/$t-turbo-off.txt"
cat "$L/$t-turbo-off.txt"
bash "$D/fhwp_arms.sh" "$t"
