#!/bin/bash
cd /srv/qubes-lab/repos || exit 1
show() { echo "== $1 $2 $3"; git -C $1 show "$2:$3" 2>/dev/null | sed -n "$4p" | nl -ba -v $(echo $4 | cut -d, -f1) | cut -c1-150; }
show qubes-app-linux-usb-proxy 4591e95c053a7092b42cee2216739e1d217ac4e5 qubesusbproxy/core3ext.py 646,662
show qubes-core-admin v4.3.53 qubes-rpc/qubes.GetDate 1,45
show qubes-core-qrexec v4.3.15 daemon/qrexec-daemon.c 182,188
show qubes-core-qrexec v4.3.15 daemon/qrexec-daemon.c 1544,1556
show qubes-core-qrexec v4.3.15 daemon/qrexec-client.c 44,46
show qubes-core-qrexec v4.3.15 daemon/qrexec-client.c 396,400
show qubes-core-agent-linux 573c5c057134b6966c2d507e671d7f55dfbd5e1b network/qubes-iptables 37,40
show qubes-core-agent-linux 573c5c057134b6966c2d507e671d7f55dfbd5e1b network/qubes-iptables 58,60
show qubes-core-agent-linux 573c5c057134b6966c2d507e671d7f55dfbd5e1b network/qubes-setup-dnat-to-ns 140,175
echo "== qvc release4.3 sha"; git -C qubes-video-companion rev-parse origin/release4.3
show qubes-video-companion origin/release4.3 sender/webcam.py 38,43
show qubes-core-admin a9419362d5b9acfb72f855c8037f8d7323180505 qubes/api/admin.py 1425,1433
show qubes-core-qrexec v4.3.15 qubes-rpc-dom0/policy.RegisterArgument 1,200 | grep -n -E "open|chmod|umask|write|policy.d|60-registered" | head
echo "== tags exist upstream?"; for r in qubes-core-admin:v4.3.53 qubes-core-qrexec:v4.3.15; do git -C ${r%%:*} rev-parse "${r##*:}^{commit}"; done
