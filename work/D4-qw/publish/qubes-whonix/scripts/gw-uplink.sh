#!/bin/bash
# Lane D4-qw: runs as root in the throwaway gateway e2e-d4qw-gw on perf3bm (no sys-net there).
# Tor's only uplink: Socks5Proxy 127.0.0.1:1080 -> qrexec -> dom0 service e2e_d4qw.Socks.
set -e
cat > /run/systemd/system/d4qw-uplink.socket <<'EOF'
[Socket]
ListenStream=127.0.0.1:1080
Accept=yes
EOF
cat > /run/systemd/system/d4qw-uplink@.service <<'EOF'
[Service]
ExecStart=/usr/bin/qrexec-client-vm dom0 e2e_d4qw.Socks
StandardInput=socket
StandardOutput=socket
StandardError=journal
EOF
systemctl daemon-reload
systemctl start d4qw-uplink.socket
grep -q '^Socks5Proxy 127.0.0.1:1080' /usr/local/etc/torrc.d/50_user.conf 2>/dev/null || \
  echo 'Socks5Proxy 127.0.0.1:1080' >> /usr/local/etc/torrc.d/50_user.conf
grep -v '^#' /usr/local/etc/torrc.d/50_user.conf | grep -v '^$' || true
systemctl restart tor@default
sleep 2
systemctl is-active tor@default d4qw-uplink.socket
