. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-3: journal back end, one sender sends many lines while a second sender sends 150"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
push $S1 gen06.py
push $S2 gen06.py
push $S2 slow06.py
push $R jcount06.sh
run qvm-features --unset $R vm-config.log-backend
g $S1 user 'python3 /tmp/gen06.py bulk > /tmp/bulk.txt; wc -l /tmp/bulk.txt'
g $S2 user 'python3 /tmp/gen06.py slow > /tmp/slow.txt; wc -l /tmp/slow.txt'
g $R root 'systemd-analyze cat-config systemd/journald.conf | grep -v "^#" | grep -E "RateLimit|ForwardToWall|MaxLevelWall|Storage|SystemMaxUse" || echo "journald.conf: no settings outside comments"'

both() {
    local label=$1 s p1 p2
    s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
    echo "-- $label (receiver clock $s)"
    qvm-run -p --no-gui --no-autostart -u user $S1 "qrexec-client-vm $R qubes.Log < /tmp/bulk.txt | grep -c OK" > $L/06-3-$label-s1.out 2>&1 &
    p1=$!
    sleep 4
    g $R root 'for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done'
    qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK" > $L/06-3-$label-s2.out 2>&1 &
    p2=$!
    wait $p1 $p2
    echo "OK replies: $S1=$(cat $L/06-3-$label-s1.out) for 200000 lines, $S2=$(cat $L/06-3-$label-s2.out) for 150 lines"
    sleep 5
    g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
}

both default-journald
echo "== 06-3b: the second sender alone"
s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
echo "OK replies: $S2=$(qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK") for 150 lines"
sleep 5
g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
echo "== 06-3c: journald rate limiting switched off in the receiver"
g $R root 'mkdir -p /run/systemd/journald.conf.d && printf "[Journal]\nRateLimitIntervalSec=0\nRateLimitBurst=0\n" > /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && systemd-analyze cat-config systemd/journald.conf | grep -E "^RateLimit"'
both rate-limit-off
g $R root 'rm -f /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && echo "journald drop-in removed"'
echo "# END 06-B3"
