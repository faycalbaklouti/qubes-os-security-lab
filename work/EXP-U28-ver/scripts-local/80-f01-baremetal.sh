#!/bin/bash
# firewall.rst "Opening a single TCP port to other network-isolated qube" (qubes-doc main 43dfee9c), run on bare-metal Qubes OS 4.3.2.
# The host is shared, so the three qubes carry a prefix and the policy file is 29-e2e-u28v.policy; the policy lines are the page's, with these names.
set -u
D=/root/e2e/u28v; mkdir -p $D
CLIENT=e2e-u28v-untrusted; SVC=e2e-u28v-mytcp-service; BIS=e2e-u28v-mytcp-service-bis
POL=/etc/qubes/policy.d/29-e2e-u28v.policy
hdr() { echo; echo "######## $*"; }
in_client() { timeout 120 qvm-run -p --no-gui $CLIENT "$1" 2>&1 </dev/null; echo "[qvm-run rc=$?]"; }
set_policy() { hdr "$1"; shift; printf '%s\n' "$@" > $POL; echo "--- $POL now contains:"; cat $POL; sleep 2; }
journal() { echo "--- dom0 journal since $T0 (qrexec policy decisions):"; journalctl -b --since "$T0" --no-pager -o cat 2>/dev/null | grep -E "qubes.ConnectTCP.*$CLIENT" | sed -e 's/^/    /' | tail -$1; }
decide() { echo "--- installed policy code, same requests (pol.py):"; python3 $D/pol.py "$@" 2>/dev/null | sed -e 's/^/    /'; }
wait_listen() { echo "for i in \$(seq 1 30); do ss -Hltn | grep -q ':$1 ' && break; sleep 1; done"; }
wait_closed() { echo "for i in \$(seq 1 30); do ss -Hltn | grep -q ':$1 ' || break; sleep 1; done"; }
connect() {
  local spec=$1 localport=$2
  echo "--- [user@$CLIENT]$ qvm-connect-tcp $spec ; curl http://localhost:$localport/"
  in_client "qvm-connect-tcp $spec; $(wait_listen $localport); curl -s -S -m 20 http://localhost:$localport/; echo \"[curl exit \$?]\"; sudo pkill -x socat; $(wait_closed $localport)"
}
raw_call() {
  local target=$1 port=$2
  echo "--- [user@$CLIENT]$ printf 'GET / HTTP/1.0\\r\\n\\r\\n' | qrexec-client-vm $target qubes.ConnectTCP+$port"
  in_client "printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm '$target' qubes.ConnectTCP+$port > /tmp/raw.out 2>&1; rc=\$?; tr -d '\r' < /tmp/raw.out | grep -v -E '^(Server|Date|Content-|Last-Modified|HTTP/1.0 200|$)'; echo \"[qrexec-client-vm exit \$rc]\""
}
service() {
  local qube=$1 port=$2 text=$3
  timeout 90 qvm-run -p --no-gui -u root "$qube" "mkdir -p /run/svc$port && echo '$text' > /run/svc$port/index.html && cd /run/svc$port && (setsid python3 -m http.server $port --bind 127.0.0.1 >/dev/null 2>&1 &) ; for i in \$(seq 1 30); do ss -Hltn | grep -q ':$port ' && break; sleep 1; done; ss -Hltn | grep ':$port '" 2>&1 </dev/null
}
echo "== bare-metal dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-qrexec-dom0 qubes-core-dom0; xl info | grep -E "xen_version|xen_extra" | tr '\n' ' '; echo; echo "KSM run flag: $(cat /sys/kernel/mm/ksm/run)"
echo "--- shipped default for this service (90-default.policy):"; grep -n -B5 "^qubes.ConnectTCP" /etc/qubes/policy.d/90-default.policy
[ -e $POL ] && { echo "unexpected: $POL already exists"; exit 4; }

hdr "qubes"
for q in $CLIENT $SVC $BIS; do
  qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=800 --prop maxmem=0 $q
  qvm-start --skip-if-running $q; echo "start $q rc=$? $(date -u +%T)"
done
qvm-ls --raw-data --fields name,state,class,template,netvm $CLIENT $SVC $BIS
hdr "versions in the qubes, the qubes.ConnectTCP service file"
timeout 60 qvm-run -p --no-gui $SVC 'rpm -q qubes-core-agent qubes-core-qrexec socat; ls -l /etc/qubes-rpc/qubes.ConnectTCP' 2>&1 </dev/null
hdr "TCP listeners in the stock target qube before the test adds any (ss -Hltnp, as root)"
timeout 60 qvm-run -p --no-gui -u root $SVC 'ss -Hltnp' 2>&1 </dev/null; echo "[rc=$?]"
hdr "test services (python3 -m http.server, all bound to 127.0.0.1)"
service $SVC 444 "SERVICE-444 on mytcp-service (the service the page opens)"
service $SVC 8443 "OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)"
service $SVC 445 "SERVICE-445 on mytcp-service (not the qube example 3 names for port 445)"
service $BIS 445 "SERVICE-445 on mytcp-service-bis (the qube example 3 names for port 445)"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM A1: page as written, example 1" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "::444" 444
echo "--- now a port the page never mentions:"
connect "8443:@default:8443" 8443
raw_call @default 8443
raw_call @default 22
journal 10
decide "qubes.ConnectTCP+444 $CLIENT @default" "qubes.ConnectTCP+8443 $CLIENT @default" "qubes.ConnectTCP+22 $CLIENT @default" "qubes.ConnectTCP+65535 $CLIENT @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM A2: page as written, example 2 (instead of the previous line)" "qubes.ConnectTCP * $CLIENT $SVC allow"
connect "10444:$SVC:444" 10444
connect "18443:$SVC:8443" 18443
journal 6
decide "qubes.ConnectTCP+444 $CLIENT $SVC" "qubes.ConnectTCP+8443 $CLIENT $SVC"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM A3: page as written, example 3 (its +445 line added to the file after example 1's line)" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS"
connect "::445" 445
connect "::444" 444
journal 6
decide "qubes.ConnectTCP+445 $CLIENT @default" "qubes.ConnectTCP+444 $CLIENT @default"
T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM A3b: the same two page lines with the +445 line first" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC"
connect "::445" 445
journal 4
decide "qubes.ConnectTCP+445 $CLIENT @default" "qubes.ConnectTCP+444 $CLIENT @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM B1: patched example 1 (+444)" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "::444" 444
connect "8443:@default:8443" 8443
raw_call @default 8443
raw_call @default 22
journal 10
decide "qubes.ConnectTCP+444 $CLIENT @default" "qubes.ConnectTCP+8443 $CLIENT @default" "qubes.ConnectTCP+22 $CLIENT @default" "qubes.ConnectTCP+65535 $CLIENT @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM B2: patched example 2 (+444)" "qubes.ConnectTCP +444 $CLIENT $SVC allow"
connect "10444:$SVC:444" 10444
connect "18443:$SVC:8443" 18443
journal 6
decide "qubes.ConnectTCP+444 $CLIENT $SVC" "qubes.ConnectTCP+8443 $CLIENT $SVC"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM B3: patched example 1, then example 3's +445 line added after it" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS"
connect "::445" 445
connect "::444" 444
journal 6
decide "qubes.ConnectTCP+445 $CLIENT @default" "qubes.ConnectTCP+444 $CLIENT @default" "qubes.ConnectTCP+8443 $CLIENT @default"

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM B4: example 4 (permanent binding with systemd) under the patched example 1 policy" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC"
cat > $D/my-tcp-service.socket <<'EOF'
[Unit]
Description=my-tcp-service

[Socket]
ListenStream=127.0.0.1:444
Accept=true

[Install]
WantedBy=sockets.target
EOF
cat > $D/my-tcp-service@.service <<'EOF'
[Unit]
Description=my-tcp-service

[Service]
ExecStart=qrexec-client-vm '' qubes.ConnectTCP+444
StandardInput=socket
StandardOutput=inherit
EOF
for f in my-tcp-service.socket my-tcp-service@.service; do timeout 60 qvm-run -p --no-gui -u root $CLIENT "cat > /rw/config/$f" < $D/$f; echo "[wrote /rw/config/$f rc=$?]"; done
echo "--- the page's rc.local lines, run by hand as root in the client qube:"
in_client "sudo cp -r /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service /lib/systemd/system/ && sudo systemctl daemon-reload && sudo systemctl start my-tcp-service.socket; systemctl is-active my-tcp-service.socket"
echo "--- [user@$CLIENT]$ curl http://localhost:444/"
in_client "$(wait_listen 444); curl -s -S -m 30 http://localhost:444/; echo \"[curl exit \$?]\""
in_client "sudo systemctl stop my-tcp-service.socket; sudo rm -f /lib/systemd/system/my-tcp-service.socket /lib/systemd/system/my-tcp-service@.service /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service; sudo systemctl daemon-reload; $(wait_closed 444); echo units-removed"
journal 3

T0=$(date '+%Y-%m-%d %H:%M:%S')
set_policy "ARM C: fix reverted, the page's example 1 line again" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "8443:@default:8443" 8443
raw_call @default 8443
journal 6
decide "qubes.ConnectTCP+444 $CLIENT @default" "qubes.ConnectTCP+8443 $CLIENT @default"

hdr "cleanup"
rm -f $POL
for q in $CLIENT $SVC $BIS; do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q; echo "removed $q rc=$?"; done
echo "left: $(ls /etc/qubes/policy.d/ | grep -c e2e-u28v) policy file(s), $(qvm-ls --raw-list | grep -c e2e-u28v) qube(s)"
echo "[[F01-END $(date -u +%FT%TZ)]]"
