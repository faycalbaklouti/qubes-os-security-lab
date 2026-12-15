A disposable loses the firewall rules it inherited from its disposable template when qubesd restarts. It then has the default rule, which accepts all traffic.

Security grounds: a compromised named disposable can send traffic to destinations that its disposable template blocks. This works once the disposable starts after a qubesd restart, for example after a reboot, because the firewall qube then enforces the default rule for it. The attack needs a disposable template with rules that restrict traffic, which the default configuration doesn't have. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1.

qubesd copies the rules of the disposable template in memory before the disposable's directory exists, and never saves them. Once the directory exists, it now saves the copied rules if they differ from what it loads from disk. For a disposable template with the default rules, it still writes no `firewall.xml` and fires no `firewall-changed` event.

qubesd now also schedules the expiry of a temporary rule that the disposable inherits. If the disposable is removed first, qubesd can log `firewall save error` when the rule expires, as it already does for any qube removed with its own pending temporary rule. QubesOS/qubes-core-admin#999 reworks that timer.

Disposables created before this change have no saved copy of the rules they inherited. One without a `firewall.xml` will have the default rule after a qubesd restart, until its rules are set again.

I tested a named disposable whose disposable template had `drop` as its only rule. These were the results after a qubesd restart:

| `qubes-core-dom0` | Rule listed for the named disposable | Its 3 pings to the upstream qube |
|---|---|---|
| 4.3.55-1, unmodified | `accept` | 3 answered |
| built from `release4.3` plus this change | `drop` | none answered |
| 4.3.55-1, installed again | `accept` | 3 answered |

I also started a disposable with `qvm-run --dispvm` before each restart. In each run it listed the same rule as the named disposable, but I didn't probe its traffic after the restart. The new unit test failed on the base, passed with the fix and failed again after reverting it. Qubes OS 4.3 is affected. On `release4.3` the change applies as it is, and only the test needs a different place in its file. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md) has the scripts and the logs of the live runs, and [the record of the checks](PROOF_URL) has the complete output of the unit test and the container run.

<details>
<summary>Unmodified 4.3.55-1: the rules are gone after the qubesd restart</summary>

I ran `bash s1000.sh stock` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/s1000.sh)) in dom0 after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/package-swaps.txt), and it wrote [logs/run1/s1000-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-stock.log). The package is 4.3.55-1 from `current-testing`. The swap log shows `rpm -K` reporting its signature as OK. The script failed to create its packet counter, so ignore the `Error:` lines and the second number of each PROBE line. The first number of a `PROBE` line counts the replies to ping. It is a result only where `qvm-run` ran ping in the qube, not where `qvm-run` failed or timed out. The count of `firewall.xml` in the backup is always 0, because the file sits inside an encrypted member of the archive. The restored file and the rule after the restart are the check. The expiry check of this run restarted qubesd before the temporary rule ended, so it has no result, and the second run replaces it. The restore step of this run failed on a wrong `qvm-backup-restore` option, `--yes`. The run with the unmodified package installed again covers the backup and the restore.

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

I ran `bash s1000.sh patched`, which wrote [logs/run1/s1000-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-patched.log). The package is the 4.3 branch (4.3.55) plus this change to `qubes/vm/dispvm.py`. It was built with `rpmbuild` from the spec file of the repository, as the [build log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/build-rpm.log) shows. The packet counter failed here too. In this run `qvm-run --dispvm` couldn't start a disposable of the template with the default rules, probably for lack of memory. Its probe printed the `qvm-run` usage and the error `no such domain`, so it has no result. The second run shows that such a disposable starts with the default rule and no `firewall.xml`. That run didn't probe its traffic.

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

I ran `bash s1000.sh reverted`, which wrote [logs/run1/s1000-reverted.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run1/s1000-reverted.log). The packet counter failed here too. The qrexec calls timed out for the `qvm-run --dispvm` disposable of the template with the default rules, so this probe has no result. `test-named0` failed to start three times before it ran. The `qvm-appmenus` traceback for the restored qube has nothing to do with the firewall.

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
<summary>Second run, unmodified 4.3.55-1: qubesd already logs the error for a qube removed with its own temporary rule</summary>

I ran `bash s1000x.sh stock` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/scripts/s1000x.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/package-swaps.txt), and it wrote [logs/run2/s1000x-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/s1000x-stock.log). I didn't restart qubesd during this check. `test-ax` shows what the unmodified qubesd logged for a qube removed while its own temporary rule was pending. The disposable of `test-dvmx` logged nothing, because the unmodified qubesd never set its timer.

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
<summary>Second run, with this change: qubesd logs the same error for the disposable of a template with a temporary rule</summary>

I ran `bash s1000x.sh patched`, which wrote [logs/run2/s1000x-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/logs/run2/s1000x-patched.log). With this change, qubesd logged the same lines for the disposable of `test-dvmx` (`disp3091`) when its rule ended. The timer belongs to `Firewall`, which QubesOS/qubes-core-admin#999 reworks. Part 2 started a disposable of the template with the default rules. It had no `firewall.xml` and the rule `accept`, and I didn't probe its traffic.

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

I ran the tests of the changed modules three times in a Fedora 41 container with [arms.sh](PROOF_BASE/scripts/arms.sh). `arm1` is the parent with only the new test added, `arm2` is this commit, and `arm3` is this commit with `qubes/vm/dispvm.py` reverted. The output of the script, [arms.txt](PROOF_BASE/unit-arms/arms.txt), is below. [The record of these checks](PROOF_URL) has the complete log of each run.

```
base 54618967645f712a6cab3f412b29584d8a2a75d1
head 7c22a020d9249bc364e18b9a394d144057af4c23 tree f8a23152675d8f26384a7054a3f8053ad809068f
test files: qubes/tests/vm/dispvm.py
non-test files: qubes/vm/dispvm.py
arm1 tree 6c62fc7930d9b361723fd1ed87bd9ccfa1fcbcc8
arm3 tree 6c62fc7930d9b361723fd1ed87bd9ccfa1fcbcc8
== arm1 (0057f9e976e77a2bab220231099fd39fe0de81f1): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 104 passed, 2 xfailed, 7 warnings in 11.46s
failed-or-error ids: 1
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_034_inherited_firewall_saved
1 failed, 104 passed, 2 xfailed, 7 warnings in 11.46s
== arm2 (7c22a020d9249bc364e18b9a394d144057af4c23): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=0
podman exit=0
105 passed, 2 xfailed, 7 warnings in 11.32s
failed-or-error ids: 0
105 passed, 2 xfailed, 7 warnings in 11.32s
== arm3 (802a5ab3fc1f93ce80df72a9fc251e20cc9c3ae7): ./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 104 passed, 2 xfailed, 7 warnings in 11.42s
failed-or-error ids: 1
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_034_inherited_firewall_saved
1 failed, 104 passed, 2 xfailed, 7 warnings in 11.42s
```

</details>

<details>
<summary>Tests and lint in a Fedora 41 container, on this commit and on its parent</summary>

I ran the commands of the CI jobs of the repository on this commit and on its parent, `main` 54618967, with [ci-run.sh](PROOF_BASE/scripts/ci-run.sh). [The record of these checks](PROOF_URL) has the complete logs, the versions and the environment of both runs.

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

Exit codes and last lines on this commit, from [exit-codes.txt](PROOF_BASE/tests-and-lint/this-commit/exit-codes.txt) and the logs of [the test suite](PROOF_BASE/tests-and-lint/this-commit/tests.log), [pylint](PROOF_BASE/tests-and-lint/this-commit/pylint.log), [mypy](PROOF_BASE/tests-and-lint/this-commit/mypy.log) and [black](PROOF_BASE/tests-and-lint/this-commit/black.log):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
19 failed, 1068 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 194.06s (0:03:14)
------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 63 source files
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

On the parent, from [exit-codes.txt](PROOF_BASE/tests-and-lint/parent/exit-codes.txt) and [the log of the test suite](PROOF_BASE/tests-and-lint/parent/tests.log):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
19 failed, 1067 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 193.58s (0:03:13)
```

The same 55 tests fail or error on both trees. Their ids are the same, byte for byte, in [the list for this commit](PROOF_BASE/tests-and-lint/this-commit/failed-ids.txt) and [the list for the parent](PROOF_BASE/tests-and-lint/parent/failed-ids.txt). Most of them are storage and pool tests that the container can't run. The four `rpc_import` tests and `test_264_kernelopts_common_gpu` passed in an earlier run of the same container image on another host. That run's [list of failing tests](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/failed-ids.txt) doesn't have them, so their result depends on the host.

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
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_00_import
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_01_import_with_size
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_02_import_not_enough_data
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_03_import_too_much_data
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
FAILED qubes/tests/vm/qubesvm.py::TC_90_QubesVM::test_264_kernelopts_common_gpu
```

</details>

Fixes QubesOS/qubes-issues#11318

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
