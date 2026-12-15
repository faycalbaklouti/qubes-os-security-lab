#!/bin/bash
# Lane UNBLOCK-VNC: RFB handshake from inside e2e-vnc-gui to its own loopback addresses. Usage: local-check.sh LABEL
L="$1"; G=e2e-vnc-gui; P=/root/e2e/unblock-vnc
echo; echo "### [$L] local clients inside $G: 127.0.0.1:5900 and [::1]:5900 ($(date -u +%FT%TZ))"
qvm-run -q -p -u root "$G" 'cat > /tmp/rfb_probe.py' < "$P/rfb_probe.py"
qvm-run -q -p "$G" 'python3 /tmp/rfb_probe.py 127.0.0.1 5900; python3 /tmp/rfb_probe.py ::1 5900'
