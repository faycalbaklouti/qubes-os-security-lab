#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214/work/qubes-core-admin
git show --format= e54b1cd2 -- qubes/ext/pci.py qubes/utils.py | grep '^[+-]' | grep -v '^+++\|^---' > /tmp/udr-rel.txt
git show --format= 48cc783a29 -- qubes/ext/pci.py qubes/utils.py | grep '^[+-]' | grep -v '^+++\|^---' > /tmp/udr-main.txt
echo "rel lines: $(wc -l < /tmp/udr-rel.txt) main lines: $(wc -l < /tmp/udr-main.txt)"
diff /tmp/udr-rel.txt /tmp/udr-main.txt; echo "diff-exit=$?"
rm -f /tmp/udr-rel.txt /tmp/udr-main.txt
