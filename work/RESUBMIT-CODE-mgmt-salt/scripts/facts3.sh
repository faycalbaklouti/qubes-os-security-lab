#!/bin/sh
R=/srv/qubes-lab/repos
git -C $R/qubes-core-admin show origin/main:qubes/vm/qubesvm.py | sed -n '1810,1830p;1915,1990p'
echo "=== dispvm main on_domain_shutdown"
git -C $R/qubes-core-admin show origin/main:qubes/vm/dispvm.py | sed -n '855,900p'
echo "=== 4.4-dev lab base on aws4?"
