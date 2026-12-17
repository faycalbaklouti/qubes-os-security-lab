. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-1: qubes.Log receiver with two senders, file back end"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
P=/etc/qubes/policy.d/29-e2e-u36v.policy
F=/home/user/e2e-u36v.log
echo "== 06-0: qubes and the shipped policy"
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=sys-firewall --property maxmem=1500 $R
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S1
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S2
up $R
up $S1
up $S2
g $R root 'rpm -q qubes-core-agent qubes-utils-libs systemd glibc; sha256sum /usr/lib/qubes/vm-log; ls -la /etc/qubes-rpc/qubes.Log'
grep -rn 'qubes.Log' /etc/qubes/policy.d/ || echo "no qubes.Log line in /etc/qubes/policy.d"
python3 $H/pol.py $S1 $R qubes.Log
gcall $S1 $R qubes.Log 20 'shipped policy probe'
echo "== 06-0b: test policy for the two senders"
printf '%s\n' "qubes.Log * $S1 $R allow" "qubes.Log * $S2 $R allow" > $P
run cat $P
python3 $H/pol.py $S1 $R qubes.Log $S2 $R qubes.Log
echo "== 06-1: file back end, both senders at the same time, 3 runs"
push $S1 gen06.py
push $S2 gen06.py
push $R count06.sh
g $S1 user 'python3 /tmp/gen06.py long > /tmp/s1.txt; wc -l /tmp/s1.txt'
g $S2 user 'python3 /tmp/gen06.py short > /tmp/s2.txt; wc -l /tmp/s2.txt'
run qvm-features $R vm-config.log-backend file://$F
for r in 1 2 3; do
    g $R user ": > $F"
    qvm-run -p --no-gui --no-autostart -u user $S1 "qrexec-client-vm $R qubes.Log < /tmp/s1.txt | grep -c OK" > $L/06-1-run$r-s1.out 2>&1 &
    p1=$!
    sleep 1
    qvm-run -p --no-gui --no-autostart -u user $S2 "qrexec-client-vm $R qubes.Log < /tmp/s2.txt | grep -c OK" > $L/06-1-run$r-s2.out 2>&1 &
    p2=$!
    wait $p1 $p2
    echo "RUN $r OK replies: $S1=$(cat $L/06-1-run$r-s1.out) for 3000 lines, $S2=$(cat $L/06-1-run$r-s2.out) for 300 lines"
    g $R user "bash /tmp/count06.sh $F $S1 $S2"
done
echo "== 06-1b: write() calls for one 3,950-byte line (needs strace in the receiver)"
g $R root 'dnf -y -q install strace > /dev/null 2>&1; rpm -q strace'
push $R strace06.sh
g $R user "bash /tmp/strace06.sh $F $S1"
echo "# END 06-B1"
