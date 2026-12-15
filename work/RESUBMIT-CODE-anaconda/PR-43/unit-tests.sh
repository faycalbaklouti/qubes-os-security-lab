#!/bin/bash
# Runs in the key-test image with the base build's anaconda-core installed (for /etc/anaconda/anaconda.conf):
# /stock = anaconda 41.35 + patches 0001-0047, /work = the same + 0048, /rpms = the base build.
set -u
rpm -i --nosignature /rpms/anaconda-core-41.35-4.fc41.x86_64.rpm /rpms/anaconda-tui-41.35-4.fc41.x86_64.rpm
rpm -q python3-kickstart python3 anaconda-core | tr '\n' ' '; echo
for t in stock work; do
  rm -rf /tmp/w && cp -a /$t /tmp/w && cd /tmp/w
  top_srcdir=/tmp/w PYTHONPATH=/tmp/w:/tmp/w/dracut python3 -m unittest discover -s tests/unit_tests/dracut_tests -p 'test_*.py' > /tmp/ut-$t.log 2>&1
  echo "== /$t: exit $?"; grep -E '^(Ran |OK|FAILED|ERROR:|FAIL:)' /tmp/ut-$t.log | sort | uniq -c
  grep -A14 -m1 -E '^(ERROR|FAIL):' /tmp/ut-$t.log | tail -14
done
