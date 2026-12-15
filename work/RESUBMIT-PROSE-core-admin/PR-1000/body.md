A disposable loses the firewall rules it inherited from its disposable template when qubesd restarts. It then has the default rule, which accepts all traffic.

Security grounds: software in a compromised named disposable controls what the disposable sends. If the disposable starts after a qubesd restart, for example after a reboot, the firewall qube enforces the default rule for it. So the software can reach destinations that the rules of the disposable template block. The attack needs a disposable template with rules that restrict traffic, which the default configuration doesn't have. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1 and a disposable template whose only rule was `drop`, as the first row of the table below shows.

qubesd copies the rules of the disposable template in memory before the disposable's directory exists, and never saves them. Once the directory exists, qubesd now saves the copied rules if they differ from what it loads from disk. For a disposable template with the default rules, qubesd still writes no `firewall.xml` and fires no `firewall-changed` event.

Saving also arms the timer of an inherited temporary rule, so qubesd can log `firewall save error` when such a rule ends after its disposable was removed.

A disposable created before the fix has no `firewall.xml` if its rules came only from a restricted disposable template. It has the default rule after the next qubesd restart, or has it already, so users should set its rules again.

With the disposable template whose only rule was `drop`, after a qubesd restart:

| `qubes-core-dom0` | Rule listed for the named disposable | Its 3 pings to the upstream qube |
|---|---|---|
| 4.3.55-1, unmodified | `accept` | 3 answered |
| built from `release4.3` plus this change | `drop` | none answered |
| 4.3.55-1, installed again | `accept` | 3 answered |

A disposable that kept running across the restart listed the same rules, but I didn't probe its traffic. The new unit test fails without the change and passes with it. Qubes OS 4.3 is affected. On `release4.3` only the test needs to move, because its neighbouring tests don't exist there. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md) has the scripts, the logs of the live runs and the other checks.

<details>
<summary>Unmodified 4.3.55-1: the rules are gone after the qubesd restart</summary>

[logs/run1/s1000-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-stock.log), made in dom0 by `bash s1000.sh stock` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/s1000.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/package-swaps.txt). The test record says the package is 4.3.55-1 from `current-testing`. The swap log shows `rpm -K` reporting its signature as OK. The script failed to create its packet counter, so ignore the `Error:` lines and the second number of each PROBE line. Only a successful ping command gives a result. The count of `firewall.xml` in the backup is always 0, because the file sits inside an encrypted member of the archive. The restored file and the rule after the restart are the check. The side-effect check restarts qubesd before the temporary rule ends, so it can't show anything, and the second run replaces it. The backup step of this run used a wrong `qvm-backup-restore` option, and the run with the unmodified package again covers it.

```
### run stock  [2026-12-14T17:15:23Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
installed qubes/vm/dispvm.py sha256 4f2c57d03b29e71fe2c1b693e8a3f01f3c81c014795a623c5836067e0d49ead8; domain-create-on-disk handler lines: 0
Error: syntax error, unexpected icmp, expecting string or last
add counter inet rcca icmp
                      ^^^^
Error: syntax error, unexpected newline
add rule inet rcca post oifname eth0 icmp type echo-request counter name icmp
                                                                             ^
firewall qube test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch; upstream address 10.137.0.23

### side-effect check, started first: disposable template test-dvmx with a temporary rule (accept icmp, ends in 240 s), then drop  [2026-12-14T17:16:46Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +239s   -
1   drop    -     -         -        -               -          -       -
    qvm-run --dispvm=test-dvmx true: exit 0 (the disposable is removed when the command ends)

### disposable template test-dvm with the single rule drop  [2026-12-14T17:17:46Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### named disposable test-named right after creation  [2026-12-14T17:17:48Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    test-named: no firewall.xml

### disposable started with qvm-run --dispvm=test-dvm  [2026-12-14T17:17:50Z]
    disp8906 running
    disp8906: no firewall.xml
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
    PROBE disp8906 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### restart qubesd  [2026-12-14T17:18:27Z]
    qubesd active

### after the qubesd restart  [2026-12-14T17:18:28Z]
  test-named:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
  disp8906:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start test-named and check what its firewall qube enforces  [2026-12-14T17:18:29Z]
    QubesDB of test-fw for test-named (/qubes-firewall/10.138.28.72/):
      0000 = action=accept
      policy = drop
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
    PROBE test-named -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0

### must keep working: disposable template test-dvm0 with the default rules  [2026-12-14T17:19:11Z]
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
    disp3118 running
    disp3118: no firewall.xml
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
    PROBE disp3118 -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0

### must keep working: a disposable's own rule changes are kept  [2026-12-14T17:20:38Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    test-named0: firewall.xml present (278 bytes)
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
Error: syntax error, unexpected icmp, expecting string or last
list counter inet rcca icmp
                       ^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### backup and restore of test-named, then a qubesd restart  [2026-12-14T17:20:41Z]


    backup exit 0; firewall.xml in the backup: 0
    removed: qvm-check: test-named: non-existent!
                          [--location-is-service] [--paranoid-mode]
                          backup_location [vms ...]
qvm-backup-restore: error: unrecognized arguments: --yes
    restore exit 2
    test-named: no firewall.xml
  test-named after the restore:
usage: qvm-firewall [--verbose] [--quiet] [--help] [--version] [--reload]
                    [--raw]
                    VMNAME {add,del,list,reset} ...
qvm-firewall: error: no such domain: 'test-named'

### restart qubesd  [2026-12-14T17:21:01Z]
    qubesd active
  test-named after the restore and a qubesd restart:
usage: qvm-firewall [--verbose] [--quiet] [--help] [--version] [--reload]
                    [--raw]
                    VMNAME {add,del,list,reset} ...
qvm-firewall: error: no such domain: 'test-named'

### side-effect check: qubesd log since the start of this run, after the temporary rule's end  [2026-12-14T17:21:02Z]
    (lines found: 0)

### cleanup of this run's disposables and templates  [2026-12-14T17:21:23Z]
test-fw test-up 

### end stock  [2026-12-14T17:21:55Z]
```

</details>

<details>
<summary>With this change: the rules survive the restart, a backup and a restore</summary>

[logs/run1/s1000-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-patched.log), made by `bash s1000.sh patched`. The package is the 4.3 branch (4.3.55) plus this change to `qubes/vm/dispvm.py`. It was built with `rpmbuild` from the spec file of the repository, as the [build log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/build-rpm.log) shows. The packet counter failed here too. In this run the `qvm-run --dispvm` disposable of the template with the default rules didn't start, and the test record puts that down to a shortage of memory. Its probe printed only the `qvm-run` usage and has no result. The second run shows that such a disposable starts with the default rule and no `firewall.xml`, but it doesn't check its connectivity.

```
### run patched  [2026-12-14T17:40:32Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.rcca1000.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
installed qubes/vm/dispvm.py sha256 22d69d3159123c7d62a8a4ee5b4d3ff87399c7dfee32dc2842af1cd6f9c656fc; domain-create-on-disk handler lines: 1
firewall qube test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch; upstream address 10.137.0.23

### side-effect check, started first: disposable template test-dvmx with a temporary rule (accept icmp, ends in 240 s), then drop  [2026-12-14T17:40:35Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +239s   -
1   drop    -     -         -        -               -          -       -
    qvm-run --dispvm=test-dvmx true: exit 0 (the disposable is removed when the command ends)

### disposable template test-dvm with the single rule drop  [2026-12-14T17:41:20Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### named disposable test-named right after creation  [2026-12-14T17:41:22Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    test-named: firewall.xml present (166 bytes)

### disposable started with qvm-run --dispvm=test-dvm  [2026-12-14T17:41:24Z]
    disp9443 running
    disp9443: firewall.xml present (166 bytes)
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE disp9443 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### restart qubesd  [2026-12-14T17:42:04Z]
    qubesd active

### after the qubesd restart  [2026-12-14T17:42:05Z]
  test-named:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disp9443:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### start test-named and check what its firewall qube enforces  [2026-12-14T17:42:05Z]
    QubesDB of test-fw for test-named (/qubes-firewall/10.138.6.247/):
      0000 = action=drop
      policy = drop
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### must keep working: disposable template test-dvm0 with the default rules  [2026-12-14T17:42:44Z]
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
     running
    : no firewall.xml
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
usage: qvm-run [--verbose] [--quiet] [--help] [--version] [--user USER]
               [--autostart] [--no-autostart] [--pass-io] [--localcmd COMMAND]
               [--gui] [--no-gui] [--colour-output COLOUR]
               [--colour-stderr COLOUR] [--no-colour-output]
               [--no-colour-stderr] [--filter-escape-chars]
               [--no-filter-escape-chars] [--service] [--no-shell]
               [--dispvm [DISPOSABLE_TEMPLATE] | --all] [--exclude EXCLUDE]
               [VMNAME] COMMAND ...
qvm-run: error: no such domain: "ping -c 3 -i 0.5 -W 1 10.137.0.23 | grep -o '[0-9]* received'"
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE  -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0

### must keep working: a disposable's own rule changes are kept  [2026-12-14T17:56:12Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    test-named0: firewall.xml present (278 bytes)
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### backup and restore of test-named, then a qubesd restart  [2026-12-14T17:56:15Z]


    backup exit 0; firewall.xml in the backup: 0
    removed: qvm-check: test-named: non-existent!

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
    restore exit 0
    test-named: firewall.xml present (166 bytes)
  test-named after the restore:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### restart qubesd  [2026-12-14T17:56:45Z]
    qubesd active
  test-named after the restore and a qubesd restart:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### side-effect check: qubesd log since the start of this run, after the temporary rule's end  [2026-12-14T17:56:47Z]
    (lines found: 0)

### cleanup of this run's disposables and templates  [2026-12-14T17:56:47Z]
test-fw test-mgmt test-store test-tgt test-up 

### end patched  [2026-12-14T17:57:25Z]
```

</details>

<details>
<summary>Unmodified 4.3.55-1 again: the rules are gone again</summary>

[logs/run1/s1000-reverted.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-reverted.log), made by `bash s1000.sh reverted`. The packet counter failed here too. The qrexec calls to the `qvm-run --dispvm` disposable of the template with the default rules timed out, so this probe has no result. `test-named0` failed to start three times before it ran. The `qvm-appmenus` traceback for the restored qube has nothing to do with the firewall.

```
### run reverted  [2026-12-14T18:01:55Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
installed qubes/vm/dispvm.py sha256 4f2c57d03b29e71fe2c1b693e8a3f01f3c81c014795a623c5836067e0d49ead8; domain-create-on-disk handler lines: 0
firewall qube test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch; upstream address 10.137.0.23

### side-effect check, started first: disposable template test-dvmx with a temporary rule (accept icmp, ends in 240 s), then drop  [2026-12-14T18:01:57Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +239s   -
1   drop    -     -         -        -               -          -       -
    qvm-run --dispvm=test-dvmx true: exit 0 (the disposable is removed when the command ends)

### disposable template test-dvm with the single rule drop  [2026-12-14T18:02:39Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### named disposable test-named right after creation  [2026-12-14T18:02:41Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    test-named: no firewall.xml

### disposable started with qvm-run --dispvm=test-dvm  [2026-12-14T18:02:42Z]
    disp2923 running
    disp2923: no firewall.xml
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE disp2923 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### restart qubesd  [2026-12-14T18:03:27Z]
    qubesd active

### after the qubesd restart  [2026-12-14T18:03:28Z]
  test-named:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
  disp2923:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start test-named and check what its firewall qube enforces  [2026-12-14T18:03:28Z]
    QubesDB of test-fw for test-named (/qubes-firewall/10.138.33.107/):
      0000 = action=accept
      policy = drop
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0

### must keep working: disposable template test-dvm0 with the default rules  [2026-12-14T18:04:12Z]
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
    disp6733 running
    disp6733: no firewall.xml
2026-12-14 18:04:34.627 qrexec-client[338366]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:04:34.629 qrexec-client[338366]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 18:04:54.954 qrexec-client[338433]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:04:54.954 qrexec-client[338433]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 18:05:15.247 qrexec-client[338471]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:05:15.247 qrexec-client[338471]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 18:10:35.593 qrexec-client[338830]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:10:35.593 qrexec-client[338830]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 18:10:55.870 qrexec-client[338834]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:10:55.870 qrexec-client[338834]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 18:11:16.104 qrexec-client[338838]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 18:11:16.104 qrexec-client[338838]: qrexec-client.c:408:main: qrexec connection timeout
    PROBE disp6733 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0
WARN: start of test-named0 failed (try 1)
WARN: start of test-named0 failed (try 2)
WARN: start of test-named0 failed (try 3)
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0

### must keep working: a disposable's own rule changes are kept  [2026-12-14T18:49:38Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    test-named0: firewall.xml present (278 bytes)
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
Error: No such file or directory
list counter inet rcca pings
                       ^^^^^
    PROBE test-named0 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0

### backup and restore of test-named, then a qubesd restart  [2026-12-14T18:50:38Z]


    backup exit 0; firewall.xml in the backup: 0
    removed: qvm-check: test-named: non-existent!

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
    restore exit 0
    test-named: no firewall.xml
  test-named after the restore:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### restart qubesd  [2026-12-14T18:52:07Z]
    qubesd active
  test-named after the restore and a qubesd restart:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### side-effect check: qubesd log since the start of this run, after the temporary rule's end  [2026-12-14T18:52:15Z]
Traceback (most recent call last):
ERROR: Failed to update appmenus for 'test-named' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <module>_    sys.exit(load_entry_point('qubesdesktop==4.3.1', 'console_scripts', 'qvm-appmenus')())_             ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 853, in main_    appmenus.appmenus_update(vm, force=args.force)_    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 699, in appmenus_update_    self.appmenus_create(vm, force=force, refresh_cache=False)_    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 319, in appmenus_create_    self._appmenus_create_onedir(_    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~^_        vm, force=force, refresh_cache=refresh_cache, dispvm=False,_        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^_        keep_dispvm=dispvm)_        ^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 343, in _appmenus_create_onedir_    os.makedirs(appmenus_dir)_    ~~~~~~~~~~~^^^^^^^^^^^^^^_  File "<frozen os>", line 228, in makedirs_FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/test-named/apps'_
    (lines found: 2)

### cleanup of this run's disposables and templates  [2026-12-14T18:52:15Z]
test-fw test-mgmt test-store test-tgt test-up 

### end reverted  [2026-12-14T18:54:41Z]
```

</details>

<details>
<summary>Second run, unmodified 4.3.55-1: a qube removed with its own temporary rule already logs the error</summary>

[logs/run2/s1000x-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/s1000x-stock.log), made by `bash s1000x.sh stock` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/s1000x.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/package-swaps.txt). qubesd was not restarted during this check. `test-ax` shows what qubesd logs today for a qube removed while its own temporary rule is pending. The disposable of `test-dvmx` logs nothing, because it never gets the timer.

```
### run stock  [2026-12-14T19:44:51Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
installed qubes/vm/dispvm.py sha256 4f2c57d03b29e71fe2c1b693e8a3f01f3c81c014795a623c5836067e0d49ead8; domain-create-on-disk handler lines: 0
qubesd main pid 364354, active since Mon 2026-12-14 19:40:04 UTC

### 1a. disposable template test-dvmx with a temporary rule (accept icmp, ends in 180 s), then drop; one disposable is created from it and removed  [2026-12-14T19:44:51Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +179s   -
1   drop    -     -         -        -               -          -       -
    qvm-run --dispvm=test-dvmx true: exit 0 at 2026-12-14T19:45:31Z (the disposable is removed when the command ends); the rule ends at 2026-12-14T19:47:54Z
    disposables of test-dvmx left: 

### 1b. for comparison, existing behaviour: qube test-ax with its own temporary rule (ends in 120 s), removed right away  [2026-12-14T19:45:31Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +119s   -
1   accept  -     -         -        -               -          -       -
    removed at 2026-12-14T19:45:38Z: qvm-check: test-ax: non-existent!; its rule would end at 2026-12-14T19:47:33Z

### 2. must keep working: disposable template test-dvm0 with the default rules  [2026-12-14T19:45:38Z]
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
    disposable started with qvm-run --dispvm=test-dvm0: [disp909] running
    disp909: no firewall.xml
    its rules:
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -

### 1c. qubesd log from the start of this run until 30 s after both rules' ends (same qubesd process: main pid 364354)  [2026-12-14T19:45:47Z]
2026-12-14T19:47:33+00:00 dom0 qubesd[364354]: ERROR: vm.test-ax: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
2026-12-14T19:47:33+00:00 dom0 qubesd[364354]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T19:47:33+00:00 dom0 qubesd[364354]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
2026-12-14T19:47:33+00:00 dom0 qubesd[364354]: During handling of the above exception, another exception occurred:
2026-12-14T19:47:33+00:00 dom0 qubesd[364354]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
    (lines with 'firewall save error': 2; with 'Exception in callback': 1)

### cleanup of this run's qubes  [2026-12-14T19:48:27Z]
test-mgmt test-store test-tgt 

### end stock  [2026-12-14T19:48:50Z]
```

</details>

<details>
<summary>Second run, with this change: the disposable of a template with a temporary rule logs the same error</summary>

[logs/run2/s1000x-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/s1000x-patched.log), made by `bash s1000x.sh patched`. With this change the disposable of `test-dvmx` (`disp3091`) gets the same lines at the end of its rule. The timer belongs to `Firewall`, which QubesOS/qubes-core-admin#999 reworks. In part 2 a disposable of the template with the default rules starts with no `firewall.xml` and the rule `accept`. Its connectivity wasn't probed.

```
### run patched  [2026-12-14T19:51:49Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.rcca1000.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
installed qubes/vm/dispvm.py sha256 22d69d3159123c7d62a8a4ee5b4d3ff87399c7dfee32dc2842af1cd6f9c656fc; domain-create-on-disk handler lines: 1
qubesd main pid 384129, active since Mon 2026-12-14 19:51:48 UTC

### 1a. disposable template test-dvmx with a temporary rule (accept icmp, ends in 180 s), then drop; one disposable is created from it and removed  [2026-12-14T19:51:49Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +179s   -
1   drop    -     -         -        -               -          -       -
    qvm-run --dispvm=test-dvmx true: exit 0 at 2026-12-14T19:52:29Z (the disposable is removed when the command ends); the rule ends at 2026-12-14T19:54:51Z
    disposables of test-dvmx left: 

### 1b. for comparison, existing behaviour: qube test-ax with its own temporary rule (ends in 120 s), removed right away  [2026-12-14T19:52:30Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +119s   -
1   accept  -     -         -        -               -          -       -
    removed at 2026-12-14T19:52:36Z: qvm-check: test-ax: non-existent!; its rule would end at 2026-12-14T19:54:31Z

### 2. must keep working: disposable template test-dvm0 with the default rules  [2026-12-14T19:52:37Z]
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
    disposable started with qvm-run --dispvm=test-dvm0: [disp465] running
    disp465: no firewall.xml
    its rules:
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -

### 1c. qubesd log from the start of this run until 30 s after both rules' ends (same qubesd process: main pid 384129)  [2026-12-14T19:52:45Z]
2026-12-14T19:54:31+00:00 dom0 qubesd[384129]: ERROR: vm.test-ax: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~80gu4vec'
2026-12-14T19:54:31+00:00 dom0 qubesd[384129]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T19:54:31+00:00 dom0 qubesd[384129]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~80gu4vec'
2026-12-14T19:54:31+00:00 dom0 qubesd[384129]: During handling of the above exception, another exception occurred:
2026-12-14T19:54:31+00:00 dom0 qubesd[384129]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~80gu4vec'
2026-12-14T19:54:51+00:00 dom0 qubesd[384129]: ERROR: vm.disp3091: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/disp3091/firewall.xml~co1dhdaw'
2026-12-14T19:54:51+00:00 dom0 qubesd[384129]: ERROR: Exception in callback Firewall._expire_rules()
2026-12-14T19:54:51+00:00 dom0 qubesd[384129]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/disp3091/firewall.xml~co1dhdaw'
2026-12-14T19:54:51+00:00 dom0 qubesd[384129]: During handling of the above exception, another exception occurred:
2026-12-14T19:54:51+00:00 dom0 qubesd[384129]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/disp3091/firewall.xml~co1dhdaw'
    (lines with 'firewall save error': 4; with 'Exception in callback': 2)

### cleanup of this run's qubes  [2026-12-14T19:55:25Z]
test-mgmt test-store test-tgt 

### end patched  [2026-12-14T19:55:48Z]
```

</details>

<details>
<summary>Unit test</summary>

[checks/unit-arms.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/unit-arms.txt), made by [arms.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/arms.sh). `arm1` is the base with only the new test added. `arm2` tested the tree of this commit (`f8a23152`), which the file shows under an earlier commit id. `arm3` is that tree with `qubes/vm/dispvm.py` reverted. The `losetup` lines come from the container, which has no loop devices.

```
base 54618967645f712a6cab3f412b29584d8a2a75d1
head 2d3f70a8329bc4b90826b7016fc5c35cb9c5ee49 tree f8a23152675d8f26384a7054a3f8053ad809068f
test files: qubes/tests/vm/dispvm.py
non-test files: qubes/vm/dispvm.py
arm1 tree 6c62fc7930d9b361723fd1ed87bd9ccfa1fcbcc8
arm3 tree 6c62fc7930d9b361723fd1ed87bd9ccfa1fcbcc8
== arm1 (7282a81fba20f7700607f2f25d2eb0bfe5ce1808): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 104 passed, 2 xfailed, 7 warnings in 13.80s
failed-or-error ids: 1
losetup: /tmp/tmp.h6VIFek91q: failed to set up loop device: No such file or directory
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_034_inherited_firewall_saved
1 failed, 104 passed, 2 xfailed, 7 warnings in 13.80s
== arm2 (2d3f70a8329bc4b90826b7016fc5c35cb9c5ee49): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=0
podman exit=0
105 passed, 2 xfailed, 7 warnings in 13.24s
failed-or-error ids: 0
losetup: /tmp/tmp.LVv1jN2Tru: failed to set up loop device: No such file or directory
105 passed, 2 xfailed, 7 warnings in 13.24s
== arm3 (f9890d5c788a7841974dc93dccbcf83755f68824): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 104 passed, 2 xfailed, 7 warnings in 15.92s
failed-or-error ids: 1
losetup: /tmp/tmp.qXVISMHrbL: failed to set up loop device: No such file or directory
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_034_inherited_firewall_saved
1 failed, 104 passed, 2 xfailed, 7 warnings in 15.92s
```

</details>

<details>
<summary>Tests and lint in a Fedora 41 container, on the tree of this commit and on main</summary>

I ran these commands on the tree of this commit and on `main` 54618967 with [the container script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/ci-run.sh). The test record has the [versions](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-head/versions.txt), the [environment of this tree](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-head/env.txt) and the [environment of main](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/env.txt).

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

Exit codes and last lines on the tree of this commit, from [exit-codes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-head/exit-codes.txt) and [summary-line.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-head/summary-line.txt):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 350.13s (0:05:50)
------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 63 source files
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

On `main` 54618967, from [exit-codes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/exit-codes.txt) and [summary-line.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/summary-line.txt):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 367.94s (0:06:07)
```

The 14 failed and 36 erroring tests are storage and pool tests that the container can't run. Their ids are the same on both trees, byte for byte, in [the list for this tree](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-head/failed-ids.txt) and [the list for main](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/failed-ids.txt). The test record keeps the exit codes, the last lines and the failing ids of each run. The complete output of the test-suite runs wasn't kept.

```
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_210_eq_files_by_attrs
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_001_snapshot_volume
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_005_appvm_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_006_template_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_007_resize_running
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_012_import_data_empty
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_100_remove_stale_precache_ok
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_101_remove_stale_precache_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_110_remove_stale_precache_stale
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_111_remove_stale_precache_stale_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_120_private_snapshots_disabled
```

</details>

Fixes QubesOS/qubes-issues#11318

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
