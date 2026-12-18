#!/bin/bash
set -u
for T in e2e-tbf-ws e2e-tbf-ws-dbg; do
  qvm-start --skip-if-running $T
  qvm-run -u root --pass-io --no-gui $T 'mkdir -p /var/cache/tb-binary/.cache/tb/files && cat > /var/cache/tb-binary/.cache/tb/files/tor-browser-linux-x86_64-16.0.4.tar.xz.asc' < /root/e2e/FORUM-TB-FREEZE-20261218/tor-browser-linux-x86_64-16.0.4.tar.xz.asc
  qvm-run -u root -p --no-gui $T 'printf "%s\n" 16.0.4 > /var/cache/tb-binary/.cache/tb/tbb_version_last_downloaded_save_file; find /var/cache/tb-binary/.cache -ls'
done
qvm-shutdown --wait --timeout 120 e2e-tbf-ws
