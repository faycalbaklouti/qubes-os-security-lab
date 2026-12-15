#!/bin/bash
set -u
D=${WORKDIR:-/root/doc-check}/connecttcp; mkdir -p $D
CLIENT=${CLIENT:-untrusted}; SVC=${SVC:-mytcp-service}; BIS=${BIS:-mytcp-service-bis}
POL=/etc/qubes/policy.d/${POLFILE:-30-user-networking.policy}
TEMPLATE=${TEMPLATE:-fedora-44-xfce}
hdr() { echo; echo "######## $*"; }
in_client() { timeout 120 qvm-run -p --no-gui $CLIENT "$1" 2>&1 </dev/null; echo "[qvm-run rc=$?]"; }
mark() { sleep 1; T0=$(date '+%Y-%m-%d %H:%M:%S'); }
set_policy() { hdr "$1"; shift; printf '%s\n' "$@" > $POL; echo "--- $POL now contains:"; cat $POL; sleep 2; }
journal() { echo "--- dom0 journal since $T0 (qrexec policy decisions):"; journalctl -b --since "$T0" --no-pager -o cat 2>/dev/null | grep -E "qubes\.ConnectTCP\+[0-9]+: $CLIENT -> " | sed -e 's/^/    /' | tail -$1; }
wait_listen() { echo "for i in \$(seq 1 30); do ss -Hltn | grep -q ':$1 ' && break; sleep 1; done"; }
wait_closed() { echo "for i in \$(seq 1 30); do ss -Hltn | grep -q ':$1 ' || break; sleep 1; done"; }
connect() {
  local spec=$1 localport=$2
  echo "--- [user@$CLIENT]\$ qvm-connect-tcp $spec ; curl http://localhost:$localport/"
  in_client "qvm-connect-tcp $spec; $(wait_listen $localport); curl -s -S -m 20 http://localhost:$localport/; echo \"[curl exit \$?]\"; sudo pkill -x socat; $(wait_closed $localport)"
}
raw_call() {
  local target=$1 port=$2
  echo "--- [user@$CLIENT]\$ printf 'GET / HTTP/1.0\\r\\n\\r\\n' | qrexec-client-vm $target qubes.ConnectTCP+$port"
  in_client "printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm '$target' qubes.ConnectTCP+$port > /tmp/raw.out 2>&1; rc=\$?; tr -d '\r' < /tmp/raw.out | grep -v -E '^(Server|Date|Content-|Last-Modified|HTTP/1.0 200|$)'; echo \"[qrexec-client-vm exit \$rc]\""
}
service() {
  local qube=$1 port=$2 text=$3
  timeout 90 qvm-run -p --no-gui -u root "$qube" "mkdir -p /run/svc$port && echo '$text' > /run/svc$port/index.html && cd /run/svc$port && (setsid python3 -m http.server $port --bind 127.0.0.1 >/dev/null 2>&1 &) ; for i in \$(seq 1 30); do ss -Hltn | grep -q ':$port ' && break; sleep 1; done; ss -Hltn | grep ':$port '" 2>&1 </dev/null
}

hdr "Environment"
echo "dom0, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-qrexec-dom0 qubes-core-dom0; echo "enabled dom0 repositories: $(awk '/^\[/{s=$0} /^enabled *= *1/{printf "%s ", s}' /etc/yum.repos.d/qubes-dom0.repo 2>/dev/null)"; xl info | grep -E "xen_version|xen_extra" | tr '\n' ' '; echo; echo "KSM run flag: $(cat /sys/kernel/mm/ksm/run)"
echo "--- shipped default for this service (90-default.policy):"; grep -n -B5 "^qubes.ConnectTCP" /etc/qubes/policy.d/90-default.policy
[ -e $POL ] && { echo "unexpected: $POL already exists"; exit 4; }
for q in $CLIENT $SVC $BIS; do qvm-check -q $q 2>/dev/null && { echo "unexpected: a qube named $q exists"; exit 4; }; done

hdr "The page's three qubes (throwaway app qubes, no net qube)"
for q in $CLIENT $SVC $BIS; do
  qvm-create --class AppVM --template $TEMPLATE --label red --prop netvm= --prop memory=800 --prop maxmem=0 $q
  qvm-start $q; echo "start $q rc=$?"
done
qvm-ls --raw-data --fields name,state,class,template,netvm $CLIENT $SVC $BIS
timeout 60 qvm-run -p --no-gui $SVC 'rpm -q qubes-core-agent qubes-core-qrexec socat; ls -l /etc/qubes-rpc/qubes.ConnectTCP' 2>&1 </dev/null

hdr "TCP listeners in the stock $SVC qube, before the test starts any service (ss -Hltnp, as root)"
timeout 60 qvm-run -p --no-gui -u root $SVC 'ss -Hltnp' 2>&1 </dev/null; echo "[rc=$?]"

hdr "Test services (python3 -m http.server, all bound to 127.0.0.1)"
service $SVC 444 "SERVICE-444 on $SVC (the service the page opens)"
service $SVC 8443 "OTHER-8443 on $SVC (second service, 127.0.0.1 only, not mentioned in any policy line)"
service $SVC 445 "SERVICE-445 on $SVC (not the qube example 3 names for port 445)"
service $BIS 445 "SERVICE-445 on $BIS (the qube example 3 names for port 445)"

mark
set_policy "Page as written: example 1" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "::444" 444
echo "--- now a port the page never mentions:"
connect "8443:@default:8443" 8443
raw_call @default 8443
raw_call @default 22
journal 10

mark
set_policy "Page as written: example 2 (in place of example 1's line)" "qubes.ConnectTCP * $CLIENT $SVC allow"
connect "10444:$SVC:444" 10444
connect "18443:$SVC:8443" 18443
journal 6

mark
set_policy "Page as written: example 3's +445 line added after example 1's line" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS"
connect "::445" 445
connect "::444" 444
journal 6

mark
set_policy "With this change: example 1 (+444)" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "::444" 444
connect "8443:@default:8443" 8443
raw_call @default 8443
raw_call @default 22
journal 10

mark
set_policy "With this change: example 2 (+444)" "qubes.ConnectTCP +444 $CLIENT $SVC allow"
connect "10444:$SVC:444" 10444
connect "18443:$SVC:8443" 18443
journal 6

mark
set_policy "With this change: example 1, then example 3's +445 line after it" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS"
connect "::445" 445
connect "::444" 444
connect "8443:@default:8443" 8443
journal 6

mark
set_policy "With this change: example 4 (permanent binding with systemd), under example 1's line" "qubes.ConnectTCP +444 $CLIENT @default allow target=$SVC"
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
echo "--- the page's three lines appended to /rw/config/rc.local in $CLIENT:"
timeout 60 qvm-run -p --no-gui -u root $CLIENT "cp -p /rw/config/rc.local /rw/config/rc.local.before && cat >> /rw/config/rc.local" <<'EOF'
cp -r /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service /lib/systemd/system/
systemctl daemon-reload
systemctl start my-tcp-service.socket
EOF
echo "[appended rc=$?]"
in_client "ls -l /rw/config/rc.local; tail -3 /rw/config/rc.local"
echo "--- restart $CLIENT (the page: after a first reboot)"
qvm-shutdown --wait --timeout 120 $CLIENT; echo "shutdown rc=$?"
qvm-start $CLIENT; echo "start rc=$?"
mark
echo "--- [user@$CLIENT]\$ systemctl is-active my-tcp-service.socket ; curl http://localhost:444/"
in_client "for i in \$(seq 1 60); do systemctl is-active -q my-tcp-service.socket && break; sleep 1; done; systemctl is-active my-tcp-service.socket; curl -s -S -m 30 http://localhost:444/; echo \"[curl exit \$?]\""
in_client "sudo systemctl stop my-tcp-service.socket; sudo rm -f /lib/systemd/system/my-tcp-service.socket /lib/systemd/system/my-tcp-service@.service /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service; sudo mv /rw/config/rc.local.before /rw/config/rc.local; sudo systemctl daemon-reload; $(wait_closed 444); echo units-removed"
journal 3

mark
set_policy "Change reverted: the page's example 1 line again" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC"
connect "444:@default:444" 444
connect "8443:@default:8443" 8443
raw_call @default 8443
journal 6

mark
set_policy "Change reverted: the page's example 2 line again" "qubes.ConnectTCP * $CLIENT $SVC allow"
connect "18443:$SVC:8443" 18443
journal 3

mark
set_policy "Change reverted: example 3's +445 line after the page's example 1 line again" "qubes.ConnectTCP * $CLIENT @default allow target=$SVC" "qubes.ConnectTCP +445 $CLIENT @default allow target=$BIS"
connect "::445" 445
journal 3

hdr "dom0 packages at the end of the run"
rpm -q qubes-core-qrexec-dom0 qubes-core-dom0; echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"

hdr "Cleanup"
rm -f $POL
for q in $CLIENT $SVC $BIS; do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q; echo "removed $q rc=$?"; done
echo "left: policy file present: $([ -e $POL ] && echo yes || echo no); qubes: $(for q in $CLIENT $SVC $BIS; do qvm-check -q $q 2>/dev/null && echo -n "$q "; done)"
echo "[[CONNECTTCP-END $(date -u +%FT%TZ)]]"
