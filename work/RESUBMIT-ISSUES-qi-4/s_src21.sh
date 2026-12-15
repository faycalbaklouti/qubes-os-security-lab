#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-agent-linux || exit 1
git fetch -q origin 2>/dev/null
echo "== main head"; git log -1 --format='%H %ad' --date=iso origin/main
echo "== qubes-setup-dnat-to-ns at origin/main"; git show origin/main:network/qubes-setup-dnat-to-ns | cat -n
cd /srv/qubes-lab/repos/qubes-core-admin || exit 1
git fetch -q origin 2>/dev/null
echo "== core-admin heads"; git log -1 --format='%H %ad' --date=iso origin/main; git log -1 --format='%H %ad' --date=iso origin/release4.3
echo "== qubes.GetDate main"; git show origin/main:qubes-rpc/qubes.GetDate | cat -n
echo "== diff release4.3 vs main for qubes.GetDate"; git diff origin/release4.3 origin/main -- qubes-rpc/qubes.GetDate | head -20
echo "== 16d5a733 on which branch"; git branch -r --contains 16d5a7333423497c0dcfd4ced50a69e958b0743b | head
