#!/bin/bash
ls -la /srv/qubes-lab/runs/completion-20261212/B2B/ 2>/dev/null | head -20
find /srv/qubes-lab/runs/completion-20261212 -maxdepth 4 -name 'qubes-usb-proxy-dom0-4.3.8-1.b2b*.rpm' 2>/dev/null | head -5
cd /srv/qubes-lab/repos/qubes-core-admin || exit 1
echo "== detach() at v4.3.53"; git show v4.3.53:qubes/devices.py | grep -n -A32 "    async def detach" | head -60
echo "== detach() at release4.3"; git show origin/release4.3:qubes/devices.py | grep -n -A40 "    async def detach" | head -70
echo "== 59dd525?"; git log -1 --format='%h %ad %s' --date=short 59dd525 2>&1 | head -2; git tag --contains 59dd525 2>/dev/null | grep -v mm_ | head -5
