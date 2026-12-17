# One functional check on Qubes OS: decision rule and recorded output

Apply the decision rule of part (c) of item EXP-U36-06 below to the recorded output listed under it. Answer present or absent, or another result that the rule itself names, and if the rule asks for a further statement (whether the missing lines depend on journald's rate limiting), give it too. Quote the lines from the output that the decision rests on, together with the name of the file each line comes from. Report the "Suppressed" lines and the unit fields of both senders, as the rule asks. Base every answer only on the recorded output in this file.

Recorded facts: the output below comes from the Qubes OS R4.4 development build (Qubes release 4.4.1 (Rdevel), qubes-core-dom0 4.4.1-1.99.fc41, qubes-core-agent 4.4.2-1.42.fc44 and systemd 259.10 in the receiving qube) in a nested virtual machine, with KSM off on the virtualization host and in dom0. In an earlier run of the test plan's step for part (c), the single-sender control started 19 seconds after the paired run started and stored none of its lines, so that run gave no result. This rerun keeps the default journald settings for every counted run and waits 40 seconds without traffic before each run (journald's documented default RateLimitIntervalSec is 30 seconds): C-1 is the single-sender control, C-2 the paired run, C-3 the single-sender control again, and C-4 the paired run with rate limiting switched off in the receiving qube. The script that produced the output is included after the output.

## EXP-U36-06, part (c)

### Behaviour and question (from the test plan)

Behaviour to check. On the R4.4 development build the `qubes.Log` service runs `/usr/lib/qubes/vm-log` in the receiving qube. It reads lines from the calling qube and replies `OK` once before the first line and once after each line. It writes each line to the back end that the receiving qube's feature `vm-config.log-backend` selects: the journal (no feature, or `syslog`), or a file (`file://<path>`, one `<sender> <priority> <line>` per line). A leading `<N>` sets the priority. The shipped policy has no `qubes.Log` rule, so the test adds one for two sending qubes. The questions:

- (c) with the journal back end, while one sender sends 200,000 lines, do all 150 lines of a second, slower sender reach the journal? How many reach it when the second sender sends alone, and how many with journald rate limiting switched off in the receiving qube?

### Decision rule (from the test plan)

- (c) Present: with the default journald settings fewer than 150 `e2e-u36v-snd2` lines are in the journal although `e2e-u36v-snd2` received 151 `OK` lines, while `e2e-u36v-snd2` alone gets all 150 stored. Then: if all 150 are stored with rate limiting off, report that the missing lines depend on journald's rate limiting; if lines are still missing, report that they don't. Absent: all 150 `e2e-u36v-snd2` lines are stored in the paired run with the default settings. Report the "Suppressed" lines and the unit fields of both senders either way.

### Recorded output

#### proof-raw/06-C-u36c.log

```text
# 06-C: rerun of 06 (c), journal back end, each counted run in a fresh journald rate-limit window
host=dom0 boot_id=de060b30-a525-4d8e-9639-e53b8917cf77 date=2026-12-17T22:17:04Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
== C-0: qubes, test policy, journald settings of the receiver
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=sys-firewall --property maxmem=1500 e2e-u36v-logvm
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-snd1
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-snd2
(rc=0)
$ qvm-start e2e-u36v-logvm
(rc=0)
UP e2e-u36v-logvm xid=7
$ qvm-start e2e-u36v-snd1
(rc=0)
UP e2e-u36v-snd1 xid=8
$ qvm-start e2e-u36v-snd2
(rc=0)
UP e2e-u36v-snd2 xid=9
[e2e-u36v-logvm as root]$ rpm -q qubes-core-agent qubes-utils-libs systemd glibc; sha256sum /usr/lib/qubes/vm-log; ls -la /etc/qubes-rpc/qubes.Log
qubes-core-agent-4.4.2-1.42.fc44.x86_64
qubes-utils-libs-4.4.0-1.20.fc44.x86_64
systemd-259.10-1.fc44.x86_64
glibc-2.43-10.fc44.x86_64
glibc-2.43-10.fc44.i686
34af42e69741c614ae7cd2034fb42b96fa794e09a7822f7cecadc7a1fd6ea26b  /usr/lib/qubes/vm-log
lrwxrwxrwx. 1 root root 21 Nov 29 00:00 /etc/qubes-rpc/qubes.Log -> /usr/lib/qubes/vm-log
(rc=0)
$ cat /etc/qubes/policy.d/29-e2e-u36v.policy
qubes.Log * e2e-u36v-snd1 e2e-u36v-logvm allow
qubes.Log * e2e-u36v-snd2 e2e-u36v-logvm allow
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: allow target=e2e-u36v-logvm [/etc/qubes/policy.d/29-e2e-u36v.policy:1]
POLICY qubes.Log e2e-u36v-snd2 -> e2e-u36v-logvm: allow target=e2e-u36v-logvm [/etc/qubes/policy.d/29-e2e-u36v.policy:2]
copied gen06.py to e2e-u36v-snd1:/tmp/gen06.py (rc=0)
copied gen06.py to e2e-u36v-snd2:/tmp/gen06.py (rc=0)
copied slow06.py to e2e-u36v-snd2:/tmp/slow06.py (rc=0)
copied jcount06.sh to e2e-u36v-logvm:/tmp/jcount06.sh (rc=0)
$ qvm-features --unset e2e-u36v-logvm vm-config.log-backend
(rc=0)
[e2e-u36v-snd1 as user]$ python3 /tmp/gen06.py bulk > /tmp/bulk.txt; wc -l /tmp/bulk.txt
200000 /tmp/bulk.txt
(rc=0)
[e2e-u36v-snd2 as user]$ python3 /tmp/gen06.py slow > /tmp/slow.txt; wc -l /tmp/slow.txt
150 /tmp/slow.txt
(rc=0)
[e2e-u36v-logvm as root]$ systemd-analyze cat-config systemd/journald.conf | grep -v "^#" | grep -E "RateLimit|ForwardToWall|MaxLevelWall|Storage|SystemMaxUse" || echo "journald.conf: no settings outside comments"; systemd-analyze cat-config systemd/journald.conf | grep -E "^#(RateLimitIntervalSec|RateLimitBurst|Storage)="; ls -d /var/log/journal /run/log/journal 2>&1; journalctl --disk-usage; df -h /var/log /run | tail -2
journald.conf: no settings outside comments
#Storage=persistent
#RateLimitIntervalSec=30s
#RateLimitBurst=10000
/run/log/journal
/var/log/journal
Archived and active journals take up 20.2M in the file system.
/dev/mapper/dmroot   20G  6.0G   13G  33% /
tmpfs               171M  764K  170M   1% /run
(rc=0)
== C-1: control, the second sender alone, default journald settings
-- idle 40 s, longer than the default RateLimitIntervalSec of 30 s, so the next run starts in a fresh window (2026-12-17T22:18:52Z)
-- control-before: e2e-u36v-snd2 alone (receiver clock 1797545972)
OK replies: e2e-u36v-snd2=151 for 150 lines
receiver clock at the end: 1797545980
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797545972 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 0
S2 lines in the journal: 150
missing S2 sequence numbers: 
journald lines about suppressed messages:
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=2
    _SYSTEMD_UNIT=session-2.scope
(rc=0)
== C-2: 06 (c), both senders, default journald settings
-- idle 40 s, longer than the default RateLimitIntervalSec of 30 s, so the next run starts in a fresh window (2026-12-17T22:19:46Z)
-- default-journald: both senders (receiver clock 1797546026)
[e2e-u36v-logvm as root]$ for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done
(rc=0)
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
receiver clock at the end: 1797546039
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797546026 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 35000
S2 lines in the journal: 0
missing S2 sequence numbers: 0000 0001 0002 0003 0004 0005 0006 0007 0008 0009 0010 0011 0012 0013 0014 0015 0016 0017 0018 0019 0020 0021 0022 0023 0024 0025 0026 0027 0028 0029 0030 0031 0032 0033 0034 0035 0036 0037 0038 0039 0040 0041 0042 0043 0044 0045 0046 0047 0048 0049 0050 0051 0052 0053 0054 0055 0056 0057 0058 0059 0060 0061 0062 0063 0064 0065 0066 0067 0068 0069 0070 0071 0072 0073 0074 0075 0076 0077 0078 0079 0080 0081 0082 0083 0084 0085 0086 0087 0088 0089 0090 0091 0092 0093 0094 0095 0096 0097 0098 0099 0100 0101 0102 0103 0104 0105 0106 0107 0108 0109 0110 0111 0112 0113 0114 0115 0116 0117 0118 0119 0120 0121 0122 0123 0124 0125 0126 0127 0128 0129 0130 0131 0132 0133 0134 0135 0136 0137 0138 0139 0140 0141 0142 0143 0144 0145 0146 0147 0148 0149 
journald lines about suppressed messages:
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=2
    _SYSTEMD_UNIT=session-2.scope
(no entry from e2e-u36v-snd2 to inspect)
(rc=0)
== C-3: control again, the second sender alone, default journald settings
-- idle 40 s, longer than the default RateLimitIntervalSec of 30 s, so the next run starts in a fresh window (2026-12-17T22:20:46Z)
-- control-after: e2e-u36v-snd2 alone (receiver clock 1797546086)
OK replies: e2e-u36v-snd2=151 for 150 lines
receiver clock at the end: 1797546095
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797546086 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 0
S2 lines in the journal: 150
missing S2 sequence numbers: 
journald lines about suppressed messages:
2026-12-17T22:21:27+00:00 e2e-u36v-logvm systemd-journald[231]: Suppressed 165150 messages from session-2.scope
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=2
    _SYSTEMD_UNIT=session-2.scope
(rc=0)
journald lines about suppressed messages since the start of C-2:
[e2e-u36v-logvm as root]$ journalctl --since @1797546026 --no-pager -o short-iso | grep -E 'Suppressed [0-9]+ messages'
2026-12-17T22:21:27+00:00 e2e-u36v-logvm systemd-journald[231]: Suppressed 165150 messages from session-2.scope
(rc=0)
== C-4: journald rate limiting switched off in the receiver
[e2e-u36v-logvm as root]$ mkdir -p /run/systemd/journald.conf.d && printf "[Journal]\nRateLimitIntervalSec=0\nRateLimitBurst=0\n" > /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && systemd-analyze cat-config systemd/journald.conf | grep -E "^RateLimit"
RateLimitIntervalSec=0
RateLimitBurst=0
(rc=0)
-- rate-limit-off: both senders (receiver clock 1797546102)
[e2e-u36v-logvm as root]$ for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done
(rc=0)
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
receiver clock at the end: 1797546115
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797546102 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 200000
S2 lines in the journal: 150
missing S2 sequence numbers: 
journald lines about suppressed messages:
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_SESSION=2
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-2.scope
    _SYSTEMD_SLICE=user-1000.slice
    _UID=1000
    _SYSTEMD_SESSION=2
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-2.scope
    _SYSTEMD_SLICE=user-1000.slice
(rc=0)
[e2e-u36v-logvm as root]$ rm -f /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && echo "journald drop-in removed"
journald drop-in removed
(rc=0)
== C-5: cleanup of item 06
$ rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: deny (no matching rule found)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-snd1
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-snd2
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-logvm
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-remove -f e2e-u36v-snd1 e2e-u36v-snd2 e2e-u36v-logvm
(rc=0)
# END 06-C
```

#### proof-raw/06-C.sh

```text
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
```
