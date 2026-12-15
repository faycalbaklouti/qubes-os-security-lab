#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-agent-linux || exit 1
echo "######## agent v4.3.48 network/qubes-iptables"
git show v4.3.48:network/qubes-iptables | grep -n "" | sed -n '1,80p'
echo "######## agent v4.3.48 network/qubes-ipv6.nft"
git show v4.3.48:network/qubes-ipv6.nft
echo "######## agent v4.3.48 network/qubes-ipv6-disabled.nft"
git show v4.3.48:network/qubes-ipv6-disabled.nft
echo "######## which commit introduced the ip6tables comparison"
git log --format='%h %cI %s' -S'= "ip6tables"' -- network/qubes-iptables | tail -3
git log --format='%h %cI %s' -3 -- network/qubes-iptables
echo "######## diff v4.3.48..main network/"
git diff --stat v4.3.48 origin/main -- network/qubes-iptables network/qubes-ipv6.nft network/qubes-ipv6-disabled.nft network/qubes-setup-dnat-to-ns
echo "######## agent v4.3.48 network/qubes-setup-dnat-to-ns"
git show v4.3.48:network/qubes-setup-dnat-to-ns | grep -n "" | sed -n '20,140p'
cd /srv/qubes-lab/repos/qubes-core-admin
echo "######## core-admin main qubes/api/admin.py 1420-1465"
git show origin/main:qubes/api/admin.py | sed -n '1420,1465p'
git show origin/main:version 2>/dev/null; git show origin/release4.3:version 2>/dev/null
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy
echo "######## usb-proxy main core3ext.py on_device_list_attached"
git show origin/main:qubesusbproxy/core3ext.py | grep -n "on_device_list_attached" | head -3
git show fbe494a2 --stat | tail -5
git show fbe494a2 -- qubesusbproxy/core3ext.py | head -90
git show origin/main:version; git show v4.3.8:version
cd /srv/qubes-lab/repos/qubes-video-companion
echo "######## qvc release4.3 sender/webcam.py (relevant part)"
git show origin/release4.3:sender/webcam.py | grep -n "" | sed -n '1,80p'
echo "######## qvc policies"
git grep -n "qvc.Webcam" origin/release4.3 -- '*.policy' 'qubes-rpc/*' 'policies/*' | head -10
git ls-tree -r --name-only origin/release4.3 | grep -i -E "polic" | head
git diff --stat origin/release4.3 origin/main -- sender/webcam.py
git show origin/release4.3:version 2>/dev/null; git show origin/main:version 2>/dev/null
