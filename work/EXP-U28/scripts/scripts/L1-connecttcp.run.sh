set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L1-connecttcp.log) 2>&1
echo "== L1 firewall.rst 'Opening a single TCP port to other network-isolated qube' $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
F=/etc/qubes/policy.d/30-user-networking.policy
ready mytcp-service mytcp-service-bis untrusted
for q in mytcp-service untrusted; do echo "-- $q"; qvm-run -p $q 'echo boot_id=$(cat /proc/sys/kernel/random/boot_id); rpm -q qubes-core-agent qubes-core-agent-networking socat; f=$(ls /etc/qubes-rpc/qubes.ConnectTCP /usr/lib/qubes-rpc/qubes.ConnectTCP /usr/libexec/qubes-rpc/qubes.ConnectTCP 2>/dev/null | head -1); echo "service file: $f"; cat $f; command -v qvm-connect-tcp' < /dev/null; done
echo "-- services: mytcp-service 444 (the one the page exposes), 445, and 8443 (a second service bound to 127.0.0.1 only); mytcp-service-bis 445"
qvm-run -p -u root mytcp-service 'mkdir -p /srv/p444 /srv/p445 && echo "SERVICE-444 from $(hostname)" > /srv/p444/index.html && echo "SERVICE-445 from $(hostname)" > /srv/p445/index.html; ss -ltn | grep -q "127.0.0.1:444 " || (setsid python3 -m http.server 444 --bind 127.0.0.1 --directory /srv/p444 </dev/null >/tmp/p444.log 2>&1 &); ss -ltn | grep -q "127.0.0.1:445 " || (setsid python3 -m http.server 445 --bind 127.0.0.1 --directory /srv/p445 </dev/null >/tmp/p445.log 2>&1 &); echo started' < /dev/null
qvm-run -p -u user mytcp-service 'mkdir -p ~/p8443 && echo "LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from $(hostname)" > ~/p8443/index.html; ss -ltn | grep -q "127.0.0.1:8443 " || (setsid python3 -m http.server 8443 --bind 127.0.0.1 --directory ~/p8443 </dev/null >/tmp/p8443.log 2>&1 &); echo started' < /dev/null
qvm-run -p -u root mytcp-service-bis 'mkdir -p /srv/p445 && echo "SERVICE-445 from $(hostname)" > /srv/p445/index.html; ss -ltn | grep -q "127.0.0.1:445 " || (setsid python3 -m http.server 445 --bind 127.0.0.1 --directory /srv/p445 </dev/null >/tmp/p445.log 2>&1 &); echo started' < /dev/null
sleep 3
qvm-run -p mytcp-service 'ss -ltnp | grep -E ":(444|445|8443) "' < /dev/null
qvm-run -p mytcp-service-bis 'ss -ltnp | grep -E ":445 "' < /dev/null
probe() { # $1 = port; the call qvm-connect-tcp makes, done directly with qrexec-client-vm
  qvm-run -p untrusted "printf 'GET / HTTP/1.0\r\n\r\n' | timeout 20 qrexec-client-vm @default qubes.ConnectTCP+$1 2>&1 | tail -n 1; echo \"   [qrexec-client-vm rc=\${PIPESTATUS[1]}]\"" < /dev/null
}
fwd() { # $1 = qvm-connect-tcp argument; start it in the background in untrusted (as root, ports < 1024)
  qvm-run -p -u root untrusted "pkill -f 'qvm-connect-tcp' ; pkill -f 'socat TCP-LISTEN' ; (setsid qvm-connect-tcp $1 </dev/null >/tmp/ct.log 2>&1 &); sleep 3; ss -ltnp | grep socat" < /dev/null
}
echo; echo "######## ARM 1 (page as written): $F"
printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat $F
echo "-- page: qvm-connect-tcp 444:@default:444 in untrusted, then use localhost:444"; fwd 444:@default:444
qvm-run -p untrusted 'curl -sS -m 20 http://localhost:444/' < /dev/null
echo "-- same tool, port 8443 (never opened by the page):"; fwd 8443:@default:8443
qvm-run -p untrusted 'curl -sS -m 20 http://localhost:8443/' < /dev/null
echo "-- raw qrexec calls:"; for p in 444 8443 22 631; do echo "port $p:"; probe $p; done
echo; echo "######## ARM 2 (argument pinned to the one port)"
printf 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service\n' > $F; cat $F
fwd 444:@default:444; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:444/; echo "   [curl 444 rc=$?]"' < /dev/null
fwd 8443:@default:8443; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:8443/; echo "   [curl 8443 rc=$?]"' < /dev/null
for p in 444 8443 22; do echo "port $p:"; probe $p; done
echo; echo "######## ARM 3 (page's wildcard line restored)"
printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F
for p in 444 8443; do echo "port $p:"; probe $p; done
echo; echo "######## Example 3 added after example 1 in the same file"
printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\nqubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\n' > $F; cat -n $F
fwd ::445; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:445/' < /dev/null
echo "-- +445 line placed above the wildcard line:"
printf 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\nqubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat -n $F
qvm-run -p untrusted 'curl -sS -m 20 http://localhost:445/' < /dev/null
qvm-run -p -u root untrusted "pkill -f qvm-connect-tcp; pkill -f 'socat TCP-LISTEN'; true" < /dev/null
rm -f $F
echo "== dom0 qrexec policy log lines for these calls:"; journalctl --since "-15min" -o cat | grep -E "qubes.ConnectTCP" | tail -24

echo '[[SCRIPT-END L1-connecttcp]]'
