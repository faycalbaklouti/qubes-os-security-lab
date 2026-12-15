#!/bin/bash
# Runs in the builder container: /stock = anaconda 41.35 + patches 0001-0047, /work = the same + 0048.
set -u
shellcheck --version | sed -n 2p
for f in dracut/kickstart-genrules.sh dracut/driver-updates-genrules.sh; do
  for t in stock work; do
    echo "== shellcheck /$t/$f"
    shellcheck -f gcc /$t/$f 2>&1 | sed "s|/$t/||"
  done
done
sh -n /work/dracut/kickstart-genrules.sh && echo "sh -n kickstart-genrules.sh: OK"
bash -n /work/dracut/driver-updates-genrules.sh && echo "bash -n driver-updates-genrules.sh: OK"
for t in stock work; do
  echo "== upstream dracut unit tests on /$t (none of them runs the two scripts)"
  rm -rf /tmp/w && cp -a /$t /tmp/w && cd /tmp/w
  top_srcdir=/tmp/w PYTHONPATH=/tmp/w:/tmp/w/dracut python3 -m unittest discover -s tests/unit_tests/dracut_tests -p 'test_*.py' > /tmp/ut-$t.log 2>&1
  echo "   exit $?"; grep -E '^(Ran |OK|FAILED|ERROR:|FAIL:)' /tmp/ut-$t.log | sort | uniq -c
done
