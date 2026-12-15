#!/bin/bash
# usage: b1_set.sh <boot-tag>   (lazy-FPU set, then the overhead set with its share test)
. /root/recheck/lib.sh
t=$1
bash "$D/xin_set.sh" "$t"
bash "$D/cost_arms.sh" "$t"
