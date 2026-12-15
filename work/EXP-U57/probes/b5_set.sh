#!/bin/bash
# usage: b5_set.sh <boot-tag>   (final stock boot: lazy-FPU sets, overhead set, duty-cycled HWP arms)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
bash "$D/xin_set.sh" "$t"
bash "$D/xin_fast.sh" "$t"
bash "$D/ovh_arms.sh" "$t"
bash "$D/duty_arms.sh" "$t"
