#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U22/triage-slow
L=slow-2c6e-main.log
echo "lines: $(wc -l < $L)"
echo "== XMoveResizeWindow samples (every 12000th)"
grep -a "^XMoveResizeWindow" $L | awk 'NR % 12000 == 1 || NR < 4' | cut -c1-140
echo "== distinct reasons"
grep -a -o "returns [0-9]* (reason [0-9a-f]*)" $L | sort | uniq -c
echo "== 'entirely off-screen' lines"
grep -a "entirely off-screen" $L | cut -c1-200 | head
echo "== x range seen in 'translated to'"
grep -a -o "translated to -*[0-9]*/-*[0-9]*" $L | sed 's/translated to //' | awk -F/ 'BEGIN{mn=1e9;mx=-1e9;mny=1e9;mxy=-1e9} {if($1<mn)mn=$1; if($1>mx)mx=$1; if($2<mny)mny=$2; if($2>mxy)mxy=$2} END{print "x", mn, mx, "y", mny, mxy}'
echo "== around the first wrap (x near 32760)"
n=$(grep -a -n -m1 "translated to 327[0-9][0-9]/" $L | cut -d: -f1)
[ -n "$n" ] && sed -n "$((n-2)),$((n+22))p" $L | cut -c1-200
echo "== last 30 lines before the end"
tail -34 $L | cut -c1-200
