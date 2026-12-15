#!/bin/bash
# Runs the before/after XSA check and records verbatim output.
cd "$(dirname "$0")"
S=xen-4.22.0-1.18.fc41.src.rpm
{
  echo '$ date -u; cat /proc/sys/kernel/random/boot_id; hostname'
  date -u; cat /proc/sys/kernel/random/boot_id; hostname
  echo "\$ ./check-xsa-gap.sh $S xsa"
  ./check-xsa-gap.sh "$S" xsa
} > before.txt 2>&1
{
  echo "\$ ./check-xsa-gap.sh $S xsa post-patches/05*.patch   # SRPM queue + the 8 files the fix adds"
  ./check-xsa-gap.sh "$S" xsa post-patches/05*.patch
} > after.txt 2>&1
cat before.txt after.txt
