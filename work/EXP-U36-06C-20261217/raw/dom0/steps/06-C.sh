. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-C: rerun of 06 (c), journal back end, each counted run in a fresh journald rate-limit window"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
P=/etc/qubes/policy.d/29-e2e-u36v.policy
IDLE=40

echo "== C-0: qubes, test policy, journald settings of the receiver"
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=sys-firewall --property maxmem=1500 $R
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S1
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S2
up $R
up $S1
up $S2
g $R root 'rpm -q qubes-core-agent qubes-utils-libs systemd glibc; sha256sum /usr/lib/qubes/vm-log; ls -la /etc/qubes-rpc/qubes.Log'
printf '%s\n' "qubes.Log * $S1 $R allow" "qubes.Log * $S2 $R allow" > $P
run cat $P
python3 $H/pol.py $S1 $R qubes.Log $S2 $R qubes.Log
push $S1 gen06.py
push $S2 gen06.py
push $S2 slow06.py
push $R jcount06.sh
run qvm-features --unset $R vm-config.log-backend
g $S1 user 'python3 /tmp/gen06.py bulk > /tmp/bulk.txt; wc -l /tmp/bulk.txt'
g $S2 user 'python3 /tmp/gen06.py slow > /tmp/slow.txt; wc -l /tmp/slow.txt'
g $R root 'systemd-analyze cat-config systemd/journald.conf | grep -v "^#" | grep -E "RateLimit|ForwardToWall|MaxLevelWall|Storage|SystemMaxUse" || echo "journald.conf: no settings outside comments"; systemd-analyze cat-config systemd/journald.conf | grep -E "^#(RateLimitIntervalSec|RateLimitBurst|Storage)="; ls -d /var/log/journal /run/log/journal 2>&1; journalctl --disk-usage; df -h /var/log /run | tail -2'

idle() {
    echo "-- idle $IDLE s, longer than the default RateLimitIntervalSec of 30 s, so the next run starts in a fresh window ($(date -u +%FT%TZ))"
    sleep $IDLE
}

alone() {
    local label=$1 s
    s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
    echo "-- $label: $S2 alone (receiver clock $s)"
    echo "OK replies: $S2=$(qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK") for 150 lines"
    echo "receiver clock at the end: $(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')"
    sleep 5
    g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
}

both() {
    local label=$1 s p1 p2
    s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
    echo "-- $label: both senders (receiver clock $s)"
    qvm-run -p --no-gui --no-autostart -u user $S1 "qrexec-client-vm $R qubes.Log < /tmp/bulk.txt | grep -c OK" > $L/06-C-$label-s1.out 2>&1 &
    p1=$!
    sleep 4
    g $R root 'for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done'
    qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK" > $L/06-C-$label-s2.out 2>&1 &
    p2=$!
    wait $p1 $p2
    echo "OK replies: $S1=$(cat $L/06-C-$label-s1.out) for 200000 lines, $S2=$(cat $L/06-C-$label-s2.out) for 150 lines"
    echo "receiver clock at the end: $(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')"
    sleep 5
    g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
    PAIRED_START=$s
}

echo "== C-1: control, the second sender alone, default journald settings"
idle
alone control-before
echo "== C-2: 06 (c), both senders, default journald settings"
idle
both default-journald
echo "== C-3: control again, the second sender alone, default journald settings"
idle
alone control-after
echo "journald lines about suppressed messages since the start of C-2:"
g $R root "journalctl --since @$PAIRED_START --no-pager -o short-iso | grep -E 'Suppressed [0-9]+ messages'"
echo "== C-4: journald rate limiting switched off in the receiver"
g $R root 'mkdir -p /run/systemd/journald.conf.d && printf "[Journal]\nRateLimitIntervalSec=0\nRateLimitBurst=0\n" > /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && systemd-analyze cat-config systemd/journald.conf | grep -E "^RateLimit"'
both rate-limit-off
g $R root 'rm -f /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && echo "journald drop-in removed"'
echo "== C-5: cleanup of item 06"
run rm -f $P
python3 $H/pol.py $S1 $R qubes.Log
for q in $S1 $S2 $R; do
    down $q
done
run qvm-remove -f $S1 $S2 $R
echo "# END 06-C"
