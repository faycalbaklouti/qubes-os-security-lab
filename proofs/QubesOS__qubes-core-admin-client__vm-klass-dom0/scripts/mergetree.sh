#!/bin/bash
# Lane IF1: overlap check with open PRs (git merge-tree)
cd /srv/e2e/if1/build/cac
for n in 333 36 427 428 445 466 478 491 511 523 538; do git fetch -q origin pull/$n/head:refs/remotes/pr/$n; done
chk() { git merge-tree --write-tree --name-only "$1" "$2" > /tmp/if1-mt.out 2>&1; rc=$?; if [ $rc -eq 0 ]; then echo clean; else echo "CONFLICT($(sed -n '2,20p' /tmp/if1-mt.out | grep -v '^$' | grep -v 'CONFLICT\|Auto-merging' | tr '\n' ' '))"; fi; }
for b in vm-klass-dom0 qvm-device-ls-s-filter; do
  case $b in vm-klass-dom0) prs="333 36 427 428 445 511 523 538";; *) prs="427 428 466 478 491 523";; esac
  for n in $prs; do echo "$b vs PR#$n: main+PR: $(chk origin/main pr/$n) | ours+PR: $(chk $b pr/$n)"; done
done
rm -f /tmp/if1-mt.out
