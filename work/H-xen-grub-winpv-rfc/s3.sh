#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc
S=/srv/qubes-lab/runs/master-completion-20261211/sub-v11-adversarial-x1-c-xenstored/patches
grep -n -i "1/6\|previous patch\|patch 1\|disconnect_domain\|conn_free_delayed\|lu_abort_for_conn\|conn_free_target" $S/000[2-6]-*.patch | head
cd $D/xen
for n in 2 3 4 5 6; do
  git checkout -q -B h/a-alone xenbits/staging
  git am -q $(ls $S/000$n-*.patch) >/dev/null 2>&1
  bash $D/xs-harness/build.sh $D/xen $D/xs-harness/xs_alone$n > $D/xs-harness/logs/A-build-alone-000$n.log 2>&1 && echo "000$n alone builds -Werror: ok" || echo "000$n alone build: FAIL"
  $D/xs-harness/xs_alone$n 1 2>&1 | grep -q heap-use-after-free && echo "  soft-reset UAF still present with 000$n alone (expected)"
  rm -f $D/xs-harness/xs_alone$n
done
git checkout -q h/a-mailed
bash $D/xs-harness/build.sh $D/xen $D/xs-harness/xs_mailed > $D/xs-harness/logs/A-build-mailed-stack.log 2>&1 && echo "stack builds: ok"
for m in 1 2; do $D/xs-harness/xs_mailed $m > $D/xs-harness/logs/A-mailed-stack-mode$m.log 2>&1; echo "mailed stack mode $m rc=$?"; done