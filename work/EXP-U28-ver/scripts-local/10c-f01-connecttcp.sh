#!/bin/bash
# EXP-U28-ver finding 01: firewall.rst "Opening a single TCP port to other network-isolated qube"
# Run in dom0 of the private lab u28v. Policy lines and commands are copied from qubes-doc main 43dfee9c.
set -u
. /root/u28v/lib.sh
POL=/etc/qubes/policy.d/30-user-networking.policy
u() { timeout 600 qvm-run -p --no-gui untrusted "$1" 2>&1 </dev/null; echo "[qvm-run rc=$?]"; }
arm() { hdr "$1"; shift; printf '%s\n' "$@" > $POL; echo "--- $POL now contains:"; cat $POL; sleep 3; }
jr() { echo "--- dom0 journal since $T0 (qrexec policy decisions):"; journalctl -b --since "$T0" --no-pager -o cat 2>/dev/null | grep -E "qubes.ConnectTCP" | sed -e 's/^/    /' | tail -$1; }
ev() { echo "--- installed policy code, same requests (pol.py):"; python3 /root/u28v/pol.py "$@" | sed -e 's/^/    /'; }
listening() { echo "for i in \$(seq 1 90); do ss -Hltn | grep -q ':$1 ' && break; sleep 1; done"; }
not_listening() { echo "for i in \$(seq 1 60); do ss -Hltn | grep -q ':$1 ' || break; sleep 1; done"; }
conn() { # $1 = argument given to qvm-connect-tcp, $2 = local port to curl
  echo "--- [user@untrusted]$ qvm-connect-tcp $1 ; curl http://localhost:$2/"
  u "qvm-connect-tcp $1; $(listening $2); curl -s -S -m 60 http://localhost:$2/; echo \"[curl exit \$?]\"; sudo pkill -x socat; $(not_listening $2)"
}
raw() { # $1 = target, $2 = port
  echo "--- [user@untrusted]$ printf 'GET / HTTP/1.0\\r\\n\\r\\n' | qrexec-client-vm $1 qubes.ConnectTCP+$2"
  u "printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm '$1' qubes.ConnectTCP+$2 > /tmp/raw.out 2>&1; rc=\$?; tr -d '\r' < /tmp/raw.out | grep -v -E '^(Server|Date|Content-|Last-Modified|HTTP/1.0 200|$)'; echo \"[qrexec-client-vm exit \$rc]\""
}
echo "== F01 dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-qrexec-dom0 qubes-core-dom0
[ -e $POL ] && { echo "unexpected: $POL already exists:"; cat $POL; }
echo "--- shipped default for this service (90-default.policy):"; grep -n -B5 "^qubes.ConnectTCP" /etc/qubes/policy.d/90-default.policy
echo "--- lab note: untrusted's netvm is set to none for this run only to shorten its boot in the nested lab (qrexec does not use it)"
qvm-prefs untrusted netvm ''

hdr "start qubes, one at a time ($(date -u +%T))"
for q in mytcp-service mytcp-service-bis untrusted; do ready $q || { echo "ABORT: $q not ready"; exit 3; }; done
qvm-ls --raw-data --fields name,state,class,template,netvm mytcp-service mytcp-service-bis untrusted

hdr "versions in the qubes, the qubes.ConnectTCP service file, qvm-connect-tcp"
timeout 120 qvm-run -p --no-gui mytcp-service 'rpm -q qubes-core-agent qubes-core-qrexec socat; ls -l /etc/qubes-rpc/qubes.ConnectTCP; echo "--- /usr/bin/qvm-connect-tcp (comments removed, last lines):"; grep -v -E "^\s*(#|$)" /usr/bin/qvm-connect-tcp | tail -22' 2>&1 </dev/null
hdr "TCP listeners in a stock mytcp-service before the test adds any (ss -Hltnp, as root)"
timeout 120 qvm-run -p --no-gui -u root mytcp-service 'ss -Hltnp' 2>&1 </dev/null; echo "[rc=$?]"

hdr "test services (python3 -m http.server, all bound to 127.0.0.1)"
svc() { # qube port text
  timeout 120 qvm-run -p --no-gui -u root "$1" "mkdir -p /run/svc$2 && echo '$3' > /run/svc$2/index.html && cd /run/svc$2 && (setsid python3 -m http.server $2 --bind 127.0.0.1 >/dev/null 2>&1 &) ; for i in \$(seq 1 60); do ss -Hltn | grep -q ':$2 ' && break; sleep 1; done; ss -Hltn | grep ':$2 '" 2>&1 </dev/null
}
svc mytcp-service 444 "SERVICE-444 on mytcp-service (the service the page opens)"
svc mytcp-service 8443 "OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)"
svc mytcp-service 445 "SERVICE-445 on mytcp-service (not the qube example 3 names for port 445)"
svc mytcp-service-bis 445 "SERVICE-445 on mytcp-service-bis (the qube example 3 names for port 445)"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM A1: page as written, example 1" 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service'
conn "444:@default:444" 444
conn "::444" 444
echo "--- now a port the page never mentions:"
conn "8443:@default:8443" 8443
raw @default 8443
raw @default 22
raw @default 631
jr 12
ev "qubes.ConnectTCP+444 untrusted @default" "qubes.ConnectTCP+8443 untrusted @default" "qubes.ConnectTCP+22 untrusted @default" "qubes.ConnectTCP+65535 untrusted @default" "qubes.ConnectTCP+444 work @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM A2: page as written, example 2 (instead of the previous line)" 'qubes.ConnectTCP * untrusted mytcp-service allow'
conn "10444:mytcp-service:444" 10444
conn "18443:mytcp-service:8443" 18443
jr 6
ev "qubes.ConnectTCP+444 untrusted mytcp-service" "qubes.ConnectTCP+8443 untrusted mytcp-service" "qubes.ConnectTCP+444 untrusted mytcp-service-bis"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM A3: page as written, example 3 (the +445 line added to the file after example 1's line)" 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service' 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis'
conn "::445" 445
conn "::444" 444
jr 6
ev "qubes.ConnectTCP+445 untrusted @default" "qubes.ConnectTCP+444 untrusted @default"
T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM A3b: same two page lines, +445 line placed first" 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis' 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service'
conn "::445" 445
jr 4
ev "qubes.ConnectTCP+445 untrusted @default" "qubes.ConnectTCP+444 untrusted @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM B1: patched example 1 (+444)" 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service'
conn "444:@default:444" 444
conn "::444" 444
conn "8443:@default:8443" 8443
raw @default 8443
raw @default 22
jr 10
ev "qubes.ConnectTCP+444 untrusted @default" "qubes.ConnectTCP+8443 untrusted @default" "qubes.ConnectTCP+22 untrusted @default" "qubes.ConnectTCP+65535 untrusted @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM B2: patched example 2 (+444)" 'qubes.ConnectTCP +444 untrusted mytcp-service allow'
conn "10444:mytcp-service:444" 10444
conn "18443:mytcp-service:8443" 18443
jr 6
ev "qubes.ConnectTCP+444 untrusted mytcp-service" "qubes.ConnectTCP+8443 untrusted mytcp-service"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM B3: patched example 1, then example 3's +445 line added after it" 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service' 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis'
conn "::445" 445
conn "::444" 444
jr 6
ev "qubes.ConnectTCP+445 untrusted @default" "qubes.ConnectTCP+444 untrusted @default" "qubes.ConnectTCP+8443 untrusted @default"

hdr "ARM B4: example 4 (permanent binding with systemd) under the patched example 1 policy"
printf '%s\n' 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service' > $POL; cat $POL; sleep 2
cat > /root/u28v/out/my-tcp-service.socket <<'EOF'
[Unit]
Description=my-tcp-service

[Socket]
ListenStream=127.0.0.1:444
Accept=true

[Install]
WantedBy=sockets.target
EOF
cat > /root/u28v/out/my-tcp-service@.service <<'EOF'
[Unit]
Description=my-tcp-service

[Service]
ExecStart=qrexec-client-vm '' qubes.ConnectTCP+444
StandardInput=socket
StandardOutput=inherit
EOF
for f in my-tcp-service.socket my-tcp-service@.service; do timeout 300 qvm-run -p --no-gui -u root untrusted "cat > /rw/config/$f" < /root/u28v/out/$f; echo "[wrote /rw/config/$f rc=$?]"; done
echo "--- the page's rc.local lines, run by hand as root:"
u "sudo cp -r /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service /lib/systemd/system/ && sudo systemctl daemon-reload && sudo systemctl start my-tcp-service.socket; systemctl is-active my-tcp-service.socket"
echo "--- [user@untrusted]$ curl http://localhost:444/"
u "$(listening 444); curl -s -S -m 90 http://localhost:444/; echo \"[curl exit \$?]\""
u "sudo systemctl stop my-tcp-service.socket; sudo rm -f /lib/systemd/system/my-tcp-service.socket /lib/systemd/system/my-tcp-service@.service /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service; sudo systemctl daemon-reload; $(not_listening 444); echo units-removed"

T0=$(date '+%Y-%m-%d %H:%M:%S')
arm "ARM C: fix reverted, page's example 1 line again" 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service'
conn "444:@default:444" 444
conn "8443:@default:8443" 8443
raw @default 8443
jr 6
ev "qubes.ConnectTCP+444 untrusted @default" "qubes.ConnectTCP+8443 untrusted @default"

hdr "cleanup"
rm -f $POL; echo "policy file removed: $(ls /etc/qubes/policy.d/ | grep -c user-networking) left"
qvm-prefs --default untrusted netvm; qvm-prefs untrusted netvm
echo "[[F01-END $(date -u +%FT%TZ)]]"
