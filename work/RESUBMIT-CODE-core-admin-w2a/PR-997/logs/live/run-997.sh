#!/bin/bash
# QubesOS/qubes-core-admin#997: what dom0's policy does with qubes.ConnectUDP calls from the client qube to the
# server qube, with whatever qubes-core-dom0 package is installed. usage: run-997.sh <label>
set -u
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
LABEL=$1 C=e2e-w2a-uc S=e2e-w2a-us
P30=/etc/qubes/policy.d/30-e2e-w2a-udp.policy P95=/etc/qubes/policy.d/95-e2e-w2a-wildcard.policy
say "arm $LABEL on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0; sha256sum /etc/qubes/policy.d/90-default.policy
grep -n "ConnectUDP\|ConnectTCP" /etc/qubes/policy.d/90-default.policy
rm -f $P30 $P95
# fwd <local port> <qube or empty> <remote port>: start the forwarder in the client, then send two queries through it
fwd() { r $C "pkill -f qvm-connect-udp; rm -f /root/fwd.log; (nohup qvm-connect-udp $1:$2:$3 > /root/fwd.log 2>&1 &); sleep 2
python3 /root/q.py www.qubes-os.org $1; python3 /root/q.py example.org $1; echo '[forwarder log]'; tail -3 /root/fwd.log; pkill -f qvm-connect-udp; true"; }
say "1: no rule for qubes.ConnectUDP besides the default policy"
echo "\$ qvm-connect-udp 1053:$S:53"; fwd 1053 $S 53
say "2: late wildcard, $(basename $P95): qubes.ConnectUDP * @anyvm @anyvm allow"
echo 'qubes.ConnectUDP * @anyvm @anyvm allow' > $P95
echo "\$ qvm-connect-udp 1053:$S:53"; fwd 1053 $S 53
rm -f $P95
say "3: the form of the example, $(basename $P30): qubes.ConnectUDP +53 $C @default allow target=$S"
echo "qubes.ConnectUDP +53 $C @default allow target=$S" > $P30
echo "\$ qvm-connect-udp 1053::53"; fwd 1053 "" 53
say "3b: the same rule, 200 queries in a row"
r $C "(nohup qvm-connect-udp 1053::53 > /root/fwd.log 2>&1 &); sleep 2; ok=0; for i in \$(seq 1 200); do python3 /root/q.py example.org 1053 | grep -q 'id ok' && ok=\$((ok+1)); done; echo \"answered with matching id: \$ok/200\"; pkill -f qvm-connect-udp; true"
say "4: a port outside that rule (+5353)"
echo "\$ qvm-connect-udp 1054::5353"; fwd 1054 "" 5353
say "4b: the late wildcard again, with the earlier +53 rule still in place"
echo 'qubes.ConnectUDP * @anyvm @anyvm allow' > $P95
echo "\$ qvm-connect-udp 1053::53"; fwd 1053 "" 53
echo "\$ qvm-connect-udp 1054:$S:5353 (nothing listens on 5353: a refusal and a silent port both give no answer; the log line tells them apart)"; fwd 1054 $S 5353
rm -f $P95
say "5: qvm-connect-tcp with its own rule: qubes.ConnectTCP +2222 $C $S allow"
echo "qubes.ConnectTCP +2222 $C $S allow" >> $P30
r $C "qvm-connect-tcp 2222:$S:2222 >/dev/null 2>&1; sleep 2; timeout 10 socat - TCP:127.0.0.1:2222 </dev/null; pkill -f 'TCP-LISTEN:2222|qvm-connect-tcp'; true"
say "5b: qubes.ConnectTCP without a rule for the port (+2223)"
r $C "timeout 10 qrexec-client-vm $S qubes.ConnectTCP+2223 </dev/null; echo \"qrexec-client-vm exit code: \$?\""
rm -f $P30 $P95
say "end $LABEL"
