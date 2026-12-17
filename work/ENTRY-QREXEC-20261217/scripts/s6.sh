#!/bin/sh
cd /srv/qubes-lab/repos
echo "##### features-request handlers in all repos"
grep -rn --include=*.py -E "handler\(.features-request.\)|handler\(\"features-request\"\)" . 2>/dev/null | grep -v "/tests/" | grep -v "/.git/"
cd qubes-core-admin
echo "##### misc.py diff release4.3..main"; git diff origin/release4.3 origin/main -- qubes/api/misc.py | grep -E '^[+-]' | head -80
echo "##### core_features.py handler"; awk 'NR>=25 && NR<=200' qubes/ext/core_features.py | cat -n | sed 's/^ *\([0-9]*\)/L\1+24/' | head -180

