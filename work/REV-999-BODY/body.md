A temporary firewall rule stays in force past its expiry if qubesd restarts before the rule expires, or if a disposable inherits the rule from its disposable template. `qvm-firewall` then no longer lists the rule, but the net qube keeps applying it.

Security grounds: a compromised qube keeps the network access that an expired accept rule gave it. Temporary rules are opt-in (Qube Settings can grant full access for a set time). The restart case needs no more than an update of `qubes-core-dom0`, which restarts qubesd. I reproduced both cases on Qubes OS 4.3.2: pings from the qube kept passing after the rule had expired.

Only `Firewall.save()` starts the timer that removes an expired rule, so nothing starts it for rules loaded after a restart or cloned into a disposable. Loading and cloning now start the timer too. The timer callback skips a qube removed in the meantime instead of failing with a traceback. It calls `save()` without reloading the file first, because reloading would lose a disposable's cloned rules. Saving now drops expired rules from `self.rules`, not only from the file.

For the restart case, qubesd now loads every qube's firewall at start instead of on first use. If it can't load a `firewall.xml`, it logs a warning and starts anyway. Using that qube's firewall still fails, as before.

I tested `qubes/firewall.py` and `qubes/vm/mix/net.py` from this commit, backported to 4.3.53 and installed as an RPM on Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md)). With the stock `qubes-core-dom0` 4.3.53, the net qube still applied the rule 10 minutes after expiry in the restart case. With the commit, in both cases the rule was gone from the net qube's QubesDB within 0.1 s of expiry. Eight seconds after expiry, no ping passed in either case (three in each). I didn't run main live: it is 4.4.1, and the test machine runs 4.3.2.

The new and changed unit tests fail on main and pass with the commit. The existing `test_006_auto_expire_rules` changes because its timer never ran (offline mode and `loop.time()` as the timestamp). Release 4.3 needs the fix too: the cherry-pick has two context conflicts, and the proof has the resolved backport.

<details><summary>Before: stock qubes-core-dom0 4.3.53-1, the expired rule stays in the net qube in both cases, and 10 minutes after expiry in the restart case</summary>

```
# As root in dom0, run.sh made the three runs (stock, with the commit, stock again) with the package
# swaps and every check below, then hold.sh made the 10-minute run. Their commands, written out:

# Test bed, all from fedora-44-xfce: test-up provides network and answers the pings, test-fw is the
# net qube of the others and runs qubes-firewall, test-dvm is a disposable template.
O="-q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400"
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm= test-up
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm=test-up test-fw
qvm-service test-fw qubes-firewall on
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-work
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw --property template_for_dispvms=True test-dvm
qvm-start -q test-up; qvm-start -q test-fw; qvm-start -q test-work
qvm-run -q -p --no-gui -u root test-fw 'nft add table inet e2ecnt; nft add counter inet e2ecnt cicmp;
  nft add chain inet e2ecnt post "{ type filter hook postrouting priority 300; policy accept; }";
  nft add rule inet e2ecnt post oifname eth0 icmp type echo-request counter name cicmp'

# A rule that accepts ICMP for $2 seconds, then a drop rule. The reset leaves the default accept
# rule as rule 0, and the last command deletes it.
rules() {
  qvm-firewall $1 reset
  qvm-firewall $1 add action=accept proto=icmp expire=+$2
  qvm-firewall $1 add action=drop
  qvm-firewall $1 del --rule-no 0
}

# Commands for cases A and B. A: the running qube test-work gets a rule for 100 s, then qubesd restarts.
rules test-work 100
systemctl restart qubesd
# B: a named disposable is created while its disposable template has a rule for 150 s.
rules test-dvm 150
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp

# Each check prints what qubesd lists, what the net qube enforces, and a ping counted by the nft
# counter in test-fw (test-disp the same way):
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/10.137.0.15/'
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -i 0.5 -W 1 10.137.0.11'
# and from dom0, every 0.2 s from 10 s before to 25 s after each expiry:
qubesdb-multiread -d test-fw /qubes-firewall/10.137.0.15/

# Regression checks, "still works 1-5" in the logs, each followed by the checks above.
# 1, a temporary rule ends on time without a restart:
rules test-work 20
# 2, permanent rules apply at once:
qvm-firewall test-work reset; qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-firewall test-work reset
# 3, a qube gets its rules when it starts:
qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-shutdown -q --wait --timeout 90 test-work; qvm-start -q test-work
qvm-firewall test-work reset
# 4, qubes removed while a 25 s rule is pending:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-gone
rules test-gone 25
rules test-dvm 25
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-gone2
G=$(date +%s); qvm-remove -f test-gone test-gone2
sleep 32
journalctl -u qubesd --since "@$G" -o short-iso --no-pager | grep -c 'Exception in callback'
qvm-firewall test-dvm reset
# 5, qubesd starts although a firewall.xml can't be loaded:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-bad
echo '<firewall version="3"/>' > /var/lib/qubes/appvms/test-bad/firewall.xml
systemctl restart qubesd
qvm-ls --raw-list | wc -l; qvm-firewall test-bad list
# hold.sh, the 10-minute run, then makes the checks 60, 300 and 600 s after the rule expires:
rules test-work 40
systemctl restart qubesd

# The first line of each run (host, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2) is left
# out here. It is in the raw logs.

# run.sh, first run: stock qubes-core-dom0 4.3.53-1
### run stock-before  [2026-12-14T13:24:47Z]
    qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
    9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:24:48Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +99s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:24:50Z]
    qubesd: active, started Mon 2026-12-14 13:24:51 UTC

### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:24:51Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +96s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:24:53Z]
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +148s   -
    1   drop    -     -         -        -               -          -       -
    disposable running, 141 s before the rule expires
    QubesDB of test-fw, /qubes-firewall/10.138.25.49/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:26:36Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: 8 s after the rule expired  [2026-12-14T13:27:31Z]
  disposable template:
    $ qvm-firewall test-dvm list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
  disposable:
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.138.25.49/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:27:49Z]
  A (test-work, expiry 13:26:28):
    147 samples from -9.3 s to +24.8 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +24.8 s after its expiry time
  B (test-disp, expiry 13:27:23):
    149 samples from -9.9 s to +25.0 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +25.0 s after its expiry time

### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:27:49Z]
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
    6 s after expiry:
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:28:17Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     icmp      -        -               -          -       -
    1   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:28:21Z]
    restarted test-work
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop proto=icmp
      0001 = action=accept
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:28:32Z]
    removed test-gone and test-gone2
    qubesd journal since the removal: 'Exception in callback' lines: 3
      2026-12-14T13:28:35+00:00 dom0 qubes.UpdateAppMenusFor+test-gone2-dom0[290027]: FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/test-gone2/apps.icons'
      2026-12-14T13:28:35+00:00 dom0 qubesd[279895]: ERROR: Failed to update appmenus for 'test-gone2' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <mod
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: Exception in callback Firewall._expire_rules()
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'

### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:29:12Z]

### restart qubesd  [2026-12-14T13:29:13Z]
    qubesd: active, started Mon 2026-12-14 13:29:14 UTC
    qvm-ls answers: 19 qubes listed
    $ qvm-firewall test-bad list
    Error: Unsupported firewall.xml version: 3
    exit code 1
    journal since the restart, lines about the firewall of test-bad:
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### qubesd journal of this run  [2026-12-14T13:29:21Z]
    607 lines; Traceback: 10; 'Exception in callback': 3; 'Task was destroyed': 0; 'firewall save error': 6; 'Cannot load firewall': 0
    package at the end of the run: qubes-core-dom0-4.3.53-1.fc41.noarch

### end of run stock-before  [2026-12-14T13:29:21Z]

# Journal lines of qubesd about the firewall from this run:
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: handle: <TimerHandle when=28312.231259012002 Firewall._expire_rules()>
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 623, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:         firewall_conf, permissions=0o664
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 595, in _expire_rules
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 630, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~lsw1bxqh'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: handle: <TimerHandle when=28312.23125962 Firewall._expire_rules()>
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 623, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:         firewall_conf, permissions=0o664
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~lsw1bxqh'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 595, in _expire_rules
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 630, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~lsw1bxqh'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~0yblvl95'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: handle: <TimerHandle when=28312.23126036 Firewall._expire_rules()>
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 623, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:         firewall_conf, permissions=0o664
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~0yblvl95'
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 595, in _expire_rules
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]:   File "/usr/lib/python3.13/site-packages/qubes/firewall.py", line 630, in save
2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~0yblvl95'

# hold.sh: A again with a 40 s rule, checked 1, 5 and 10 minutes after it expired
=== hold start 2026-12-14T13:39:47Z host dom0

### test bed: test-up (server, provides network) <- test-fw (runs qubes-firewall) <- test-work, test-dvm (disposable template)  [2026-12-14T13:39:47Z]
    server ip 10.137.0.11; test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch active 

### run stock-hold  [2026-12-14T13:40:14Z]
    qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
    9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### running qube, rules: accept icmp for 40 s, then drop  [2026-12-14T13:40:14Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +39s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:40:17Z]
    qubesd: active, started Mon 2026-12-14 13:40:17 UTC
    qubesd was restarted 37 s before the rule expires

### 60 s after the rule expired  [2026-12-14T13:41:54Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### 300 s after the rule expired  [2026-12-14T13:45:54Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### 600 s after the rule expired  [2026-12-14T13:50:54Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### cleanup  [2026-12-14T13:50:57Z]
qubes left: 0
package: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd active
=== HOLD-FINISHED 2026-12-14T13:51:10Z
```

Raw logs: [1-before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/1-before-stock.txt), [journal-firewall-lines-1-before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/journal-firewall-lines-1-before-stock.txt), [4-stock-10-minutes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/4-stock-10-minutes.txt), [run.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/run.sh), [hold.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/hold.sh)

</details>

<details><summary>After: 4.3.53-1 with the commit, the rule leaves the net qube's QubesDB within 0.1 s of expiry and the regression checks pass</summary>

```
# The package with the commit was built from the backport of an earlier revision of this commit.
# Its qubes/firewall.py and qubes/vm/mix/net.py are the same as in the backport of this commit
# (backport-equivalence.txt in the proof).

# run.sh, second run: 4.3.53-1 with the commit, same commands
### run patched  [2026-12-14T13:29:25Z]
    qubes-core-dom0-4.3.53-1.pr999.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    1bb4a211ca335f083dcc42d14e50d3bfc70677d878a4bd1b3c4b3ce8896202d1  firewall.py
    df234882500abb6eeff278f5b3a25ebe949473430c17fd7fe8392202ab408638  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:29:25Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +99s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:29:28Z]
    qubesd: active, started Mon 2026-12-14 13:29:28 UTC

### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:29:28Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +96s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:29:30Z]
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +148s   -
    1   drop    -     -         -        -               -          -       -
    disposable running, 141 s before the rule expires
    QubesDB of test-fw, /qubes-firewall/10.138.27.208/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:31:13Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### B: 8 s after the rule expired  [2026-12-14T13:32:08Z]
  disposable template:
    $ qvm-firewall test-dvm list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
  disposable:
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.138.27.208/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:32:26Z]
  A (test-work, expiry 13:31:05):
    149 samples from -9.9 s to +25.0 s around the expiry time
    accept rule last seen -0.22 s, first gone +0.02 s relative to its expiry time
  B (test-disp, expiry 13:32:00):
    146 samples from -9.5 s to +25.0 s around the expiry time
    accept rule last seen -0.15 s, first gone +0.09 s relative to its expiry time

### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:32:26Z]
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
    6 s after expiry:
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:32:53Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     icmp      -        -               -          -       -
    1   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:32:57Z]
    restarted test-work
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop proto=icmp
      0001 = action=accept
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:33:09Z]
    removed test-gone and test-gone2
    qubesd journal since the removal: 'Exception in callback' lines: 0

### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:33:48Z]

### restart qubesd  [2026-12-14T13:33:49Z]
    qubesd: active, started Mon 2026-12-14 13:33:50 UTC
    qvm-ls answers: 19 qubes listed
    $ qvm-firewall test-bad list
    Error: Unsupported firewall.xml version: 3
    exit code 1
    journal since the restart, lines about the firewall of test-bad:
      2026-12-14T13:33:50+00:00 dom0 qubesd[309824]: WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### qubesd journal of this run  [2026-12-14T13:33:57Z]
    534 lines; Traceback: 1; 'Exception in callback': 0; 'Task was destroyed': 0; 'firewall save error': 0; 'Cannot load firewall': 1
    package at the end of the run: qubes-core-dom0-4.3.53-1.pr999.fc41.noarch

### end of run patched  [2026-12-14T13:33:57Z]

# Journal lines of qubesd about the firewall from this run:
2026-12-14T13:33:50+00:00 dom0 qubesd[309824]: WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3
# The run's one Traceback is not from qubesd: qvm-appmenus for test-bad lost its connection when
# the script restarted qubesd (journal-traceback-2-after-patched.txt).
```

Raw logs: [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/backport-equivalence.txt), [2-after-patched.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/2-after-patched.txt), [journal-firewall-lines-2-after-patched.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/journal-firewall-lines-2-after-patched.txt), [journal-traceback-2-after-patched.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/journal-traceback-2-after-patched.txt)

</details>

<details><summary>Stock package put back: the expired rule stays again</summary>

```
# run.sh, third run: the stock package put back, same commands
### run stock-after  [2026-12-14T13:34:01Z]
    qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
    9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:34:01Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +100s   -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:34:04Z]
    qubesd: active, started Mon 2026-12-14 13:34:05 UTC

### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:34:05Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +97s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:34:07Z]
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +148s   -
    1   drop    -     -         -        -               -          -       -
    disposable running, 141 s before the rule expires
    QubesDB of test-fw, /qubes-firewall/10.138.23.249/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:35:50Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: 8 s after the rule expired  [2026-12-14T13:36:45Z]
  disposable template:
    $ qvm-firewall test-dvm list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
  disposable:
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.138.23.249/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:37:03Z]
  A (test-work, expiry 13:35:42):
    162 samples from -9.5 s to +24.8 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +24.8 s after its expiry time
  B (test-disp, expiry 13:36:37):
    161 samples from -9.0 s to +25.0 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +25.0 s after its expiry time

### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:37:03Z]
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
    6 s after expiry:
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:37:30Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     icmp      -        -               -          -       -
    1   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:37:34Z]
    restarted test-work
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop proto=icmp
      0001 = action=accept
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:37:45Z]
    removed test-gone and test-gone2
    qubesd journal since the removal: 'Exception in callback' lines: 3
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~e8m3wq_x'
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: ERROR: Exception in callback Firewall._expire_rules()
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~e8m3wq_x'
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~e8m3wq_x'
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~k5ap0lc5'
      2026-12-14T13:38:12+00:00 dom0 qubesd[311986]: ERROR: Exception in callback Firewall._expire_rules()

### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:38:25Z]

### restart qubesd  [2026-12-14T13:38:27Z]
    qubesd: active, started Mon 2026-12-14 13:38:28 UTC
    qvm-ls answers: 20 qubes listed
    $ qvm-firewall test-bad list
    Error: Unsupported firewall.xml version: 3
    exit code 1
    journal since the restart, lines about the firewall of test-bad:
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### qubesd journal of this run  [2026-12-14T13:38:34Z]
    712 lines; Traceback: 9; 'Exception in callback': 3; 'Task was destroyed': 0; 'firewall save error': 6; 'Cannot load firewall': 0
    package at the end of the run: qubes-core-dom0-4.3.53-1.fc41.noarch

### end of run stock-after  [2026-12-14T13:38:34Z]

# The run's own excerpt under "still works 4" stops after six lines. All three
# "Exception in callback Firewall._expire_rules()" lines are in journal-firewall-lines-3-stock-again.txt.

# The package swaps of all three runs, with the signature checks and the check that the stock
# files are back:
=== run start 2026-12-14T13:24:45Z host dom0
/root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
/root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm: digests OK
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  /root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
84e0771435cfae299411668211784dad859192a4487e589b6fa1af49f973c6d9  /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
rpm -V before: 1 lines: .M.......    /var/run/qubes;

### test bed: test-up (server, provides network) <- test-fw (runs qubes-firewall) <- test-work, test-dvm (disposable template)  [2026-12-14T13:24:45Z]
    server ip 10.137.0.11; test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch active 
run stock-before done 2026-12-14T13:29:21Z
[swap] 2026-12-14T13:29:21Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
[swap] /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm: digests OK
[swap] qubes-core-dom0-4.3.53-1.fc41         ########################################
[swap] 2026-12-14T13:29:25Z after:  qubes-core-dom0-4.3.53-1.pr999.fc41.noarch, qubesd active
[swap] Python files that differ from the stock package:
[swap]   ./firewall.py
[swap]   ./tests/firewall.py
[swap]   ./tests/vm/mix/net.py
[swap]   ./vm/mix/net.py
[swap] 2026-12-14T13:33:57Z before: qubes-core-dom0-4.3.53-1.pr999.fc41.noarch
[swap] /root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
[swap] qubes-core-dom0-4.3.53-1.pr999.fc41   ########################################
[swap] 2026-12-14T13:34:01Z after:  qubes-core-dom0-4.3.53-1.fc41.noarch, qubesd active
[swap] all 125 Python files of the package are the stock ones again
[swap] rpm -V qubes-core-dom0: same as before the swap (1 lines)
run patched done 2026-12-14T13:34:01Z
run stock-after done 2026-12-14T13:38:34Z

### cleanup  [2026-12-14T13:38:34Z]
qubes left: 0
package: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd active
=== RUN-FINISHED 2026-12-14T13:38:48Z
```

Raw logs: [3-stock-again.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/3-stock-again.txt), [journal-firewall-lines-3-stock-again.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/journal-firewall-lines-3-stock-again.txt), [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/live/package-swaps.txt)

</details>

<details><summary>Unit tests and lint: the new and changed tests fail on main and pass with the commit</summary>

```
# Fedora 41 container, Python 3.13.9, pytest 8.3.4, the repository's ./run-tests as CI runs it.
# "base" runs qubes/firewall.py and qubes/vm/mix/net.py from main under the tests of this commit.
# Only the warnings summary of pytest is cut here, to fit the size limit of GitHub.
# run base: main's firewall.py and vm/mix/net.py under the branch's tests
# $ podman exec -w /w/run -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec fc41 timeout 600 ./run-tests -q -p no:cacheprovider -rfE qubes/tests/firewall.py qubes/tests/vm/mix/net.py
losetup: /tmp/tmp.pQAWhHIvdT: failed to set up loop device: No such file or directory
losetup: device node /dev/loop0 (7:0) is lost. You may use mknod(1) to recover it.
running egg_info
creating test-packages/qubes.egg-info
writing test-packages/qubes.egg-info/PKG-INFO
writing dependency_links to test-packages/qubes.egg-info/dependency_links.txt
writing entry points to test-packages/qubes.egg-info/entry_points.txt
writing top-level names to test-packages/qubes.egg-info/top_level.txt
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
reading manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
adding license file 'LICENSE'
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
..............x.....x................................F.FFFs............F [ 98%]
.                                                                        [100%]
=================================== FAILURES ===================================
__________________ TC_10_Firewall.test_006_auto_expire_rules ___________________

    def test_006_auto_expire_rules(self):
        self.vm.app.vmm.offline_mode = False
        fw = qubes.firewall.Firewall(self.vm, True)
        rules = [
            qubes.firewall.Rule(None, action="drop", proto="icmp"),
            qubes.firewall.Rule(None, action="drop", proto="tcp", dstports=80),
            qubes.firewall.Rule(
                None,
                action="accept",
                proto="udp",
                dstports=67,
                expire=int(datetime.datetime.now().timestamp()) + 5,
            ),
            qubes.firewall.Rule(None, action="accept", specialtarget="dns"),
        ]
        fw.rules = list(rules)
        fw.save()
        self.assertEqual(fw.rules, rules)
        self.loop.run_until_complete(asyncio.sleep(3))
        # still old rules should be there
        self.assertEqual(fw.rules, rules)
    
        rules.pop(2)
        self.loop.run_until_complete(asyncio.sleep(3))
        # expect new rules
>       self.assertEqual(fw.rules, rules)
E       AssertionError: Lists differ: [<qub[33 chars]2a1d5c70>, <qubes.firewall.Rule object at 0x70[103 chars]e50>] != [<qub[33 chars]2a1d56d0>, <qubes.firewall.Rule object at 0x70[55 chars]bd0>]
E       
E       First differing element 2:
E       <qubes.firewall.Rule object at 0x70f12a1d5db0>
E       <qubes.firewall.Rule object at 0x70f12a1d5bd0>
E       
E       First list contains 1 additional elements.
E       First extra element 3:
E       <qubes.firewall.Rule object at 0x70f12a1d5e50>
E       
E       Diff is 650 characters long. Set self.maxDiff to None to see it.

qubes/tests/firewall.py:603: AssertionError
________________ TC_10_Firewall.test_008_load_auto_expire_rules ________________

    def test_008_load_auto_expire_rules(self):
        # saved by a qubesd that stopped before the first rule expired
        xml_txt = """<firewall version="2">
            <rules>
                <rule>
                    <properties>
                        <property name="action">accept</property>
                        <property name="expire">1373300257</property>
                    </properties>
                </rule>
                <rule>
                    <properties>
                        <property name="action">drop</property>
                    </properties>
                </rule>
            </rules>
        </firewall>
        """
        with open(os.path.join("/tmp", self.vm.firewall_conf), "w") as f:
            f.write(xml_txt)
        self.vm.app.vmm.offline_mode = False
        rules = [qubes.firewall.Rule(None, action="drop")]
        with unittest.mock.patch.object(self.vm, "fire_event") as fire_event:
            fw = qubes.firewall.Firewall(self.vm, True)
            self.loop.run_until_complete(asyncio.sleep(0))
>       fire_event.assert_called_once_with("firewall-changed")

qubes/tests/firewall.py:649: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_called_once_with(self, /, *args, **kwargs):
        """assert that the mock was called exactly once and that that call was
        with the specified arguments."""
        if not self.call_count == 1:
            msg = ("Expected '%s' to be called once. Called %s times.%s"
                   % (self._mock_name or 'mock',
                      self.call_count,
                      self._calls_repr()))
>           raise AssertionError(msg)
E           AssertionError: Expected 'fire_event' to be called once. Called 0 times.

/usr/lib64/python3.13/unittest/mock.py:990: AssertionError
_______________ TC_10_Firewall.test_009_clone_auto_expire_rules ________________

    def test_009_clone_auto_expire_rules(self):
        other = qubes.firewall.Firewall(TestVM(), False)
        other.rules = [
            qubes.firewall.Rule(None, action="accept", expire=1373300257),
            qubes.firewall.Rule(None, action="drop"),
        ]
        self.vm.app.vmm.offline_mode = False
        fw = qubes.firewall.Firewall(self.vm, False)
        with unittest.mock.patch.object(self.vm, "fire_event") as fire_event:
            fw.clone(other)
            self.loop.run_until_complete(asyncio.sleep(0))
>       fire_event.assert_called_once_with("firewall-changed")

qubes/tests/firewall.py:664: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_called_once_with(self, /, *args, **kwargs):
        """assert that the mock was called exactly once and that that call was
        with the specified arguments."""
        if not self.call_count == 1:
            msg = ("Expected '%s' to be called once. Called %s times.%s"
                   % (self._mock_name or 'mock',
                      self.call_count,
                      self._calls_repr()))
>           raise AssertionError(msg)
E           AssertionError: Expected 'fire_event' to be called once. Called 0 times.

/usr/lib64/python3.13/unittest/mock.py:990: AssertionError
________________ TC_10_Firewall.test_010_auto_expire_removed_vm ________________

    def test_010_auto_expire_removed_vm(self):
        fw = qubes.firewall.Firewall(self.vm, True)
        self.vm.app.domains.remove(self.vm)
        with unittest.mock.patch.object(self.vm, "fire_event") as fire_event:
            fw._expire_rules()
>       fire_event.assert_not_called()

qubes/tests/firewall.py:672: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_not_called(self):
        """assert that the mock was never called.
        """
        if self.call_count != 0:
            msg = ("Expected '%s' to not have been called. Called %s times.%s"
                   % (self._mock_name or 'mock',
                      self.call_count,
                      self._calls_repr()))
>           raise AssertionError(msg)
E           AssertionError: Expected 'fire_event' to not have been called. Called 1 times.
E           Calls: [call('firewall-changed')].

/usr/lib64/python3.13/unittest/mock.py:940: AssertionError
____________ TC_00_NetVMMixin.test_190_domain_load_firewall_broken _____________

    def test_190_domain_load_firewall_broken(self):
        vm = self.get_vm()
        with (
            tempfile.TemporaryDirectory() as tmpdir,
            patch("qubes.config.qubes_base_dir", tmpdir),
        ):
            os.makedirs(vm.dir_path)
            with open(
                os.path.join(vm.dir_path, vm.firewall_conf),
                "w",
                encoding="ascii",
            ) as conf:
                conf.write('<firewall version="3"/>')
>           with self.assertLogs(vm.log, "WARNING"):

qubes/tests/vm/mix/net.py:423: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 
/usr/lib64/python3.13/unittest/_log.py:84: in __exit__
    self._raiseFailure(
E   AssertionError: no logs of level WARNING or higher triggered on vm.QubesVM.test-inst-test
[warnings summary cut: the same five collection and event-loop warnings in every run]
=========================== short test summary info ============================
FAILED qubes/tests/firewall.py::TC_10_Firewall::test_006_auto_expire_rules - ...
FAILED qubes/tests/firewall.py::TC_10_Firewall::test_008_load_auto_expire_rules
FAILED qubes/tests/firewall.py::TC_10_Firewall::test_009_clone_auto_expire_rules
FAILED qubes/tests/firewall.py::TC_10_Firewall::test_010_auto_expire_removed_vm
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_domain_load_firewall_broken
5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 10.99s

# "fix" is this commit.
# run fix: the branch as it is
# $ podman exec -w /w/run -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec fc41 timeout 600 ./run-tests -q -p no:cacheprovider -rfE qubes/tests/firewall.py qubes/tests/vm/mix/net.py
losetup: /tmp/tmp.Iqv5kkvvXI: failed to set up loop device: No such file or directory
losetup: device node /dev/loop0 (7:0) is lost. You may use mknod(1) to recover it.
running egg_info
writing test-packages/qubes.egg-info/PKG-INFO
writing dependency_links to test-packages/qubes.egg-info/dependency_links.txt
writing entry points to test-packages/qubes.egg-info/entry_points.txt
writing top-level names to test-packages/qubes.egg-info/top_level.txt
reading manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
adding license file 'LICENSE'
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
..............x.....x.....................................s............. [ 98%]
.                                                                        [100%]
[warnings summary cut: the same five collection and event-loop warnings in every run]
70 passed, 1 skipped, 2 xfailed, 5 warnings in 12.26s

# The same command with one piece of the change undone or altered at a time. e3b0c44298fc1c14 is the
# sha256 of an empty diff: the checkout under test had no uncommitted changes.
base commit (origin/main): 54618967645f712a6cab3f412b29584d8a2a75d1
branch tree under test:  b9dea620aa5313c03e1ee24a959e08c4feabbf35 + working tree diff e3b0c44298fc1c14
== base: main's firewall.py and vm/mix/net.py under the branch's tests
   exit=1  5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 10.99s
   red: test_006_auto_expire_rules, test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules, test_010_auto_expire_removed_vm, test_190_domain_load_firewall_broken
== fix: the branch as it is
   exit=0  70 passed, 1 skipped, 2 xfailed, 5 warnings in 12.26s
   red: none
== no-load-schedule: load() does not schedule the timer
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 12.34s
   red: test_008_load_auto_expire_rules
== no-clone-schedule: clone() does not schedule the timer
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.63s
   red: test_009_clone_auto_expire_rules
== no-removed-check: _expire_rules() does not check that the qube still exists
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 12.54s
   red: test_010_auto_expire_removed_vm
== reload-in-timer: _expire_rules() reloads firewall.xml first, as on main
   exit=1  2 failed, 68 passed, 1 skipped, 2 xfailed, 5 warnings in 11.15s
   red: test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules
== no-purge: save() skips expired rules in the file but keeps them in self.rules, as on main
   exit=1  19 failed, 51 passed, 1 skipped, 2 xfailed, 5 warnings, 3 errors in 13.20s
   red: test_006_auto_expire_rules, test_006_auto_expire_rules (error), test_007_load_v2_empty_dsthost, test_008_load_auto_expire_rules, test_008_load_auto_expire_rules (error), test_009_clone_auto_expire_rules, test_009_clone_auto_expire_rules (error), test_010_auto_expire_removed_vm, test_141_netvm_invalid, test_142_netvm_netvm, test_143_netvm_loopback, test_144_netvm_loopback2, test_145_netvm_change, test_146_netvm_defer, test_150_ip, test_151_ip_invalid, test_160_ip6, test_161_ip6_invalid, test_170_provides_network_netvm, test_180_shutdown, test_190_domain_load_firewall_broken, test_200_vmid_to_ipv4
== future-only: the timer is scheduled only for rules that have not expired yet
   exit=1  2 failed, 68 passed, 1 skipped, 2 xfailed, 5 warnings in 10.39s
   red: test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules
== no-domain-load: no domain-load handler
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.30s
   red: test_190_domain_load_firewall_broken
== domain-load-raises: the domain-load handler lets a load error through
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.38s
   red: test_190_domain_load_firewall_broken
== domain-load-defaults: the domain-load handler falls back to the default rules when firewall.xml cannot be loaded
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.71s
   red: test_190_domain_load_firewall_broken
RUNS-DONE

# Whole-suite summaries, on main and on this commit: the first three and last two lines of each log.
# The FAILED and ERROR lines in between are in the raw logs.
# run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
...
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 355.16s (0:05:55)
exit=1

# run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
...
14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.61s (0:05:20)
exit=1

$ diff <(grep -E '^(FAILED|ERROR) ' full-suite-main.txt | sed 's/ - .*//' | sort) \
       <(grep -E '^(FAILED|ERROR) ' full-suite-branch.txt | sed 's/ - .*//' | sort) && echo same
same
# Both runs fail or error on the same 50 storage tests, none of them on the firewall, and neither
# run got to exercise them. The exceptions differ between the runs (full-suite-failure-reasons.txt):
The exception lines of the failing tests in the full pytest output of the two whole-suite runs, counted.
$ grep -E '^E +[A-Za-z_.]+(Error|Exception): ' <full output> | sed 's/^E *//' | sort | uniq -c | sort -rn

== main
# run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 355.16s (0:05:55)
50 FAILED/ERROR lines, 50 exception lines
     13 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.btrfs'
     12 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.ext4'
     12 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.xfs'
      6 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-btrfs'
      4 FileNotFoundError: [Errno 2] No such file or directory: '/usr/lib/qubes/create-snapshot'
      3 FileExistsError: [Errno 17] File exists: '/var/tmp/test-varlibqubes'

== the commit
# run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.61s (0:05:20)
50 FAILED/ERROR lines, 50 exception lines
     18 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-btrfs'
     12 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-ext4'
     12 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-xfs'
      4 FileExistsError: [Errno 17] File exists: '/var/tmp/test-varlibqubes'
      4 FileNotFoundError: [Errno 2] No such file or directory: '/usr/lib/qubes/create-snapshot'

# Lint as in .gitlab-ci.yml ("rev" is the checkout of this commit):
===== run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
LINT-DONE main
===== run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
LINT-DONE rev

# The release4.3 backport results are in release43.txt.
```

Raw logs: [base.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/revert-check/base.txt), [fix.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/revert-check/fix.txt), [revert-check-summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/revert-check-summary.txt), [full-suite-main.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/full-suite-main.txt), [full-suite-branch.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/full-suite-branch.txt), [full-suite-failure-reasons.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/full-suite-failure-reasons.txt), [lint-main.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/lint/lint-main.txt), [lint-branch.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/lint/lint-branch.txt), [release43.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/unit/release43.txt)

</details>

Fixes QubesOS/qubes-issues#11319

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 (from a draft by Claude Opus 5.5, with three test lines from an earlier revision whose model was not recorded), code review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2.

Written with AI assistance.
