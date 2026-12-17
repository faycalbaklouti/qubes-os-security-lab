#!/bin/sh
cd /srv/qubes-lab/repos/qubes-core-admin
for f in qubes-rpc/qubes.FeaturesRequest qubes-rpc/qubes.NotifyTools qubes-rpc/qubes.NotifyUpdates qubes-rpc/qubes.GetDate qubes-rpc/qubes.GetRandomizedTime qubes-rpc/qubes.ConnectTCP qubes-rpc/admin.vm.Console; do echo "##### $f"; cat -n $f | grep -v -E '^\s+[0-9]+\s+#' ; done
echo "##### qubes/api/misc.py"; cat -n qubes/api/misc.py | sed -n '1,400p' | grep -v -E '^\s+[0-9]+\s*$'
echo "##### features-request handlers"; grep -rn "features-request\|'features-request'\|features_request" qubes/ --include=*.py | grep -v tests | cut -c1-200
echo "##### release4.3 diff for misc.py and ext"; git diff --stat origin/release4.3 origin/main -- qubes/api/misc.py qubes/ext/ | tail -30

