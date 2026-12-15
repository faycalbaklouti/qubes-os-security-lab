# Traces for QubesOS/qubes-core-admin#999

These four folds are excerpts of the logs behind [README.md](README.md), the test record of [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999). They are cut from the files in `logs/`.

The qube names are the role names that README.md explains. Each fold starts with comment lines and the commands of the run. Lines that start with `#` or `#####` are notes. Everything else after the commands is log output.

Three things from the logs are left out here. One is the first output line of each run, which names the machine and its versions. The others are the end markers of the scripts and the line that black decorates with emoji. The second stock run (`3-stock-again.txt`) and the QubesDB samples are only in `logs/live/`, and the whole-suite logs appear here only as their two summary lines.

<details><summary>Before (stock package, qubes-core-dom0 4.3.53-1): the expired rule is still in the net qube's QubesDB and pings pass, 8 s and 10 minutes after expiry</summary>

```text
# All qubes use the fedora-44-xfce template. test-up provides network and answers the pings.
# test-fw is the net qube that enforces the rules, and its own net qube is test-up.
# test-work and the disposable template test-dvm use test-fw as their net qube.
# The complete script is logs/live/run.sh.

# A: a running qube
qvm-firewall test-work reset
qvm-firewall test-work add action=accept proto=icmp expire=+100
qvm-firewall test-work add action=drop
qvm-firewall test-work del --rule-no 0
systemctl restart qubesd

# B: a disposable created while its disposable template has the rule
qvm-firewall test-dvm reset
qvm-firewall test-dvm add action=accept proto=icmp expire=+150
qvm-firewall test-dvm add action=drop
qvm-firewall test-dvm del --rule-no 0
qvm-create -q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400 \
    -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp

# The checks. Their output follows. <qube> is test-work in A and test-disp in B.
qvm-firewall <qube> list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/<ip of the qube>/'
qvm-run -q -p --no-gui -u root <qube> 'ping -c 3 -i 0.5 -W 1 10.137.0.11'    # an nft counter in test-fw counts what left it
qubesdb-multiread -d test-fw /qubes-firewall/<ip of the qube>/              # from dom0, every 0.2 s around the expiry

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

# A again with expire=+40, checked 1, 5 and 10 minutes after the rule expired (logs/live/hold.sh)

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
```

</details>

<details><summary>After (patched package, 4.3.53-1.pr999): the rule is gone from the net qube's QubesDB at the first sample after its expiry time, and no ping passes</summary>

```text
# The same commands, after the script installed the patched package and restarted qubesd:
# rpm -Uvh --oldpackage --replacepkgs /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
# systemctl restart qubesd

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
```

</details>

<details><summary>Regression checks, before and after: expiry without a restart, permanent rules, qube restart, removed qubes, a firewall.xml that can't be loaded</summary>

In "still works 4" the stock run prints six journal lines under its count of three. They are the first six matches of a wider search (`Exception in callback|firewall save error|Error`), so two are app menu errors and only one of the three callback errors shows. All three are in the [journal excerpt](logs/live/journal-firewall-lines-1-before-stock.txt).

The journal summary of the patched run counts one `Traceback`. It is from `qvm-appmenus` for `test-bad`, whose connection was reset when the script restarted qubesd ([traceback excerpt](logs/live/journal-traceback-2-after-patched.txt)).

```text
##### stock package, qubes-core-dom0 4.3.53-1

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

##### patched package, 4.3.53-1.pr999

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
```

</details>

<details><summary>Unit tests and lint on the final commit: four new tests and the changed expiry test fail on the code of main and pass with the commit, and black, pylint and mypy are clean</summary>

```text
# Fedora 41 container, Python 3.13.9, pytest 8.3.4. The tests run through the repository's ./run-tests, as in CI.
# "base" is firewall.py and vm/mix/net.py from main under the tests of this commit, and "fix" is the commit.
# Each other variant undoes or alters one piece of the change. "red" lists the tests that fail.
# "working tree diff e3b0c44298fc1c14" is the hash of an empty diff: the tree under test is the commit itself.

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

# whole suite: PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests
# The summary line of main 54618967 comes first, then the one of this commit. Both logs list the same
# 50 FAILED/ERROR test IDs, all storage and storage pool tests. logs/unit/full-suite-failure-reasons.txt has the exceptions.
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 355.16s (0:05:55)
14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.61s (0:05:20)

# lint, with the commands of the CI jobs lint, checks:pylint and mypy. "rev" is the commit.
===== run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
===== run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 (from a draft by Claude Opus 5.5, with three test lines from an earlier revision whose model was not recorded), code review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, logs packaged by Gemini 4 Neon with the existing scripts, text by Claude Fable 5.2 with final edits by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5.

Written with AI assistance.
