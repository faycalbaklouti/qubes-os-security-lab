#!/bin/bash
# usage: patchcheck.sh <tree> <commit>... ; prints PRESENT (reverse applies), ABSENT (forward applies) or MIXED per commit
S=/srv/lanes/EXP-U68/src; G=$S/xen-upstream.git; t=$1; shift
for c in "$@"; do
  git -C $G show --format= $c -- xen > /tmp/exp-u68-pc.diff
  fwd=$(cd $S/$t && git apply --check /tmp/exp-u68-pc.diff 2>/dev/null && echo ok || echo fail)
  rev=$(cd $S/$t && git apply --check -R /tmp/exp-u68-pc.diff 2>/dev/null && echo ok || echo fail)
  if [ $rev = ok ]; then v=PRESENT; elif [ $fwd = ok ]; then v=ABSENT; else v="MIXED(fwd=$fwd,rev=$rev)"; fi
  printf "%-14s %-11s %s %s\n" "$t" "$c" "$v" "$(git -C $G log -1 --format=%s $c)"
done
rm -f /tmp/exp-u68-pc.diff
