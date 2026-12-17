
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
grep -rn 'device-pre-assign' --include='*.py' qubes-core-admin@main/qubes <email>/qubes qubes-app-linux-usb-proxy@main <email> 2>/dev/null | grep -v '/tests/'
echo "#### main assign()"; grep -n -A34 'async def assign' qubes-core-admin@main/qubes/devices.py | head -40
