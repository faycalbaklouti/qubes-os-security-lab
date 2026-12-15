#!/bin/bash
set -u
cd /srv/exp-u24/linux.git
rm -f objects/pack/tmp_pack_* shallow.lock 2>/dev/null
git fetch -q --shallow-exclude=v6.6.43 stable 'refs/heads/linux-6.6.y:refs/heads/linux-6.6.y'
echo "fetch-6.6 rc=$?"
git log -1 --format='%h %cs %s' linux-6.6.y
git rev-parse -q --verify v6.6.44^{commit} && echo "have v6.6.44"
git rev-list --count v6.6.44..linux-6.6.y
echo DONE-G
