#!/bin/sh
cd /srv/qubes-lab/repos
echo "##### windows.py"; cat -n qubes-core-admin/qubes/ext/windows.py | sed -n '20,80p'
echo "##### supported_features.py"; cat -n qubes-core-admin/qubes/ext/supported_features.py | sed -n '25,140p'
echo "##### services.py handler"; cat -n qubes-core-admin/qubes/ext/services.py | sed -n '218,260p'
echo "##### qvc handlers"; for f in qubes-video-companion/qubes-rpc/services/qvc.ScreenShare qubes-video-companion/qubes-rpc/services/qvc.Webcam; do echo "== $f"; cat -n $f; done
echo "##### notification proxy release4.3 vs main"; cd qubes-notification-proxy && git log -1 --format='%h %cd' --date=short origin/release4.3 && git diff --stat origin/release4.3 origin/main | tail -12; cd ..
echo "##### sdwdate-gui qrexec"; cd sdwdate-gui && git log -1 --format='%h %cd' --date=short && find . -path ./.git -prune -o -type f -print | grep -i -E "qubes|rpc" ; cat -n etc/qubes-rpc/sdwdate-gui.ConnectCheck; cd ..

