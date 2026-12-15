#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U22/out-pilot/logs
echo "##### UAF report, main-1 (first)"
n=$(grep -a -n -m1 "ERROR: AddressSanitizer" fuzz-main-1.log | cut -d: -f1)
sed -n "$((n-2)),$((n+75))p" fuzz-main-1.log | cut -c1-210
echo
echo "##### UAF report, r43-3 (first, stack heads only)"
n=$(grep -a -n -m1 "ERROR: AddressSanitizer" fuzz-r43-3.log | cut -d: -f1)
sed -n "$((n)),$((n+60))p" fuzz-r43-3.log | grep -a -E "ERROR|READ|WRITE|#[0-9] |freed by|allocated by|located" | cut -c1-200 | head -40
echo
echo "##### all UAF: frame #1..#3 distribution"
for f in fuzz-main-1.log fuzz-r43-3.log fuzz-r43-4.log; do
  grep -a -A4 "ERROR: AddressSanitizer: heap-use-after-free" $f | grep -a -E "#[1-3] " | sed -E "s/0x[0-9a-f]+/0xN/g; s/\(BuildId[^)]*\)//" | cut -c1-170 | sort | uniq -c
done
echo
echo "##### clipboard oracle, main-5"
n=$(grep -a -n -m1 "U22-CLIPBOARD" fuzz-main-5.log | cut -d: -f1)
sed -n "$((n-3)),$((n+34))p" fuzz-main-5.log | cut -c1-210
echo
echo "##### assert, main-0"
n=$(grep -a -n -m1 "U22-ASSERT" fuzz-main-0.log | cut -d: -f1)
sed -n "$((n-1)),$((n+26))p" fuzz-main-0.log | cut -c1-230
echo
echo "##### timeout, r43-3"
n=$(grep -a -n -m1 "ERROR: libFuzzer: timeout" fuzz-r43-3.log | cut -d: -f1)
sed -n "$((n-4)),$((n+22))p" fuzz-r43-3.log | cut -c1-200
