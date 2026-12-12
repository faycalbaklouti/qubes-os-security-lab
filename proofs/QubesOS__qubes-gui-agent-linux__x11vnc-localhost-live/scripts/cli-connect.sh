#!/bin/bash
# inside the client qube (user): forward 5900 with qvm-connect-tcp, then run an RFB client through it
L="$1"; G="$2"
qvm-connect-tcp "5900:$G:5900" < /dev/null > /tmp/connect-tcp.log 2>&1
for i in $(seq 50); do ss -Hltn 'sport = :5900' | grep -q . && break; sleep 0.2; done
echo "\$ qvm-connect-tcp 5900:$G:5900"
cat /tmp/connect-tcp.log
ss -ltnp 'sport = :5900'
python3 /tmp/rfb_probe.py 127.0.0.1 5900 "/tmp/vnc-$L.png"
rc=$?
echo "rfb_probe.py exit code: $rc"
pkill -f 'socat TCP-LISTEN:5900' && echo "stopped the qvm-connect-tcp socat"
exit $rc
