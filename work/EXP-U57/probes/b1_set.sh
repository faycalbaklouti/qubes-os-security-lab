#!/bin/bash
# usage: b1_set.sh <boot-tag>   (lazy-FPU set, then the overhead set with its share test)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
bash "$D/xin_set.sh" "$t"
bash "$D/ovh_arms.sh" "$t"
