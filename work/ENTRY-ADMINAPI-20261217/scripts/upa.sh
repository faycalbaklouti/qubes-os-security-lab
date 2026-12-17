
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
for br in main release4.3; do echo "#### $br"; n=$(grep -n 'device-pre-assign:usb' qubes-app-linux-usb-proxy@$br/qubesusbproxy/core3ext.py | cut -d: -f1); sed -n "$((n-2)),$((n+40))p" qubes-app-linux-usb-proxy@$br/qubesusbproxy/core3ext.py; done
