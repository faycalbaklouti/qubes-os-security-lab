#!/bin/bash
set -u
for T in ws-template ws-template-debug; do
  qvm-start --skip-if-running $T
  qvm-run -u root --pass-io --no-gui $T 'mkdir -p /var/cache/tb-binary/.cache/tb/files && cat > /var/cache/tb-binary/.cache/tb/files/tor-browser-linux-x86_64-16.0.4.tar.xz.asc' < /root/lab/tor-browser-linux-x86_64-16.0.4.tar.xz.asc
  qvm-run -u root -p --no-gui $T 'printf "%s\n" 16.0.4 > /var/cache/tb-binary/.cache/tb/tbb_version_last_downloaded_save_file; find /var/cache/tb-binary/.cache -ls'
done
qvm-shutdown --wait --timeout 120 ws-template
