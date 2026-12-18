#!/bin/bash
set -u
qvm-shutdown --wait --timeout 120 whonix-workstation-18
qvm-start e2e-tbf-ws
qvm-run -u root --pass-io --no-gui e2e-tbf-ws 'cat > /root/tb.tar.xz' < /root/e2e/FORUM-TB-FREEZE-20261218/tor-browser-linux-x86_64-16.0.4.tar.xz
qvm-run -u root -p --no-gui e2e-tbf-ws 'set -e; sha256sum /root/tb.tar.xz; mkdir -p /var/cache/tb-binary/.tb; tar -xJf /root/tb.tar.xz -C /var/cache/tb-binary/.tb/; rm /root/tb.tar.xz; ls -la /var/cache/tb-binary/.tb/tor-browser/ /var/cache/tb-binary/.tb/tor-browser/Browser | head -60; cat /var/cache/tb-binary/.tb/tor-browser/Browser/tbb_version.json; echo; grep -E "^Version|^BuildID|^Milestone" /var/cache/tb-binary/.tb/tor-browser/Browser/application.ini /var/cache/tb-binary/.tb/tor-browser/Browser/platform.ini; file /var/cache/tb-binary/.tb/tor-browser/Browser/firefox /var/cache/tb-binary/.tb/tor-browser/Browser/firefox.real 2>/dev/null || head -c 300 /var/cache/tb-binary/.tb/tor-browser/Browser/firefox; readelf -S /var/cache/tb-binary/.tb/tor-browser/Browser/libxul.so 2>/dev/null | grep -E "debuglink|build-id" ; readelf -n /var/cache/tb-binary/.tb/tor-browser/Browser/libxul.so 2>/dev/null | grep -i "build id"; df -h /'
