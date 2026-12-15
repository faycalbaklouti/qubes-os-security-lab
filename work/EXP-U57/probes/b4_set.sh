#!/bin/bash
# usage: b4_set.sh <boot-tag>   (second eager-fpu=0 boot: lazy-FPU set again, then the always-runnable fast set)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
bash "$D/xin_set.sh" "$t"
bash "$D/xin_fast.sh" "$t"
