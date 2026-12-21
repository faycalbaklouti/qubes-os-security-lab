#!/bin/bash
# XL-003: print the pirqs of QUBE that the debug-key i dump shows bound to a host IRQ.
# usage: find-pirq.sh QUBE TAG
set -u
. /root/xl003/common.sh
tid=$(xl domid "$1") || exit 1
f=$X/logs/irqs-$1-$2.txt
dump_key i "$f"
grep -oE "[ ,]d${tid}: *[0-9]+\(" "$f" | grep -oE '[0-9]+\($' | tr -d '(' | sort -n | uniq | tr '\n' ' '
echo
