<details><summary>Before: stock qubes-core-dom0 4.3.53</summary>

```
### run stock-pr1000 case 1000  [2026-12-12T14:41:13Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### disposable template e2e-l4-d10 with the single rule drop  [2026-12-12T14:41:17Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### named disposable e2e-l4-n10 right after creation  [2026-12-12T14:41:19Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    ls: cannot access '/var/lib/qubes/appvms/e2e-l4-n10/firewall.xml': No such file or directory

### unnamed disposable from e2e-l4-d10 (qvm-run --dispvm), running  [2026-12-12T14:41:19Z]
    unnamed: disp5802
    ls: cannot access '/var/lib/qubes/appvms/disp5802/firewall.xml': No such file or directory
    PROBE disp5802 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### restart qubesd  [2026-12-12T14:42:34Z]
active

### after qubesd restart  [2026-12-12T14:44:59Z]
  e2e-l4-n10:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
  disp5802:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start the named disposable and check enforcement  [2026-12-12T14:44:59Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.28.234/:
      0000 = action=accept
      policy = drop
    PROBE e2e-l4-n10 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### regression: unfirewalled disposable template -> no firewall.xml for its named disposable  [2026-12-12T14:45:58Z]
    /var/lib/qubes/appvms/e2e-l4-d10z/:
    
    /var/lib/qubes/appvms/e2e-l4-n10z/:
    PROBE e2e-l4-n10z -> 10.137.0.23: 2 received, echo requests leaving e2e-l4-fws: 3

### regression: backup + restore of the named disposable  [2026-12-12T14:48:25Z]
backup rc=0
restore rc=2
  restored e2e-l4-n10:
usage: qvm-firewall [--verbose] [--quiet] [--help] [--version] [--reload]
                    [--raw]
                    VMNAME {add,del,list,reset} ...
qvm-firewall: error: no such domain: 'e2e-l4-n10'
Traceback (most recent call last):
ERROR: Failed to update appmenus for 'e2e-l4-n10' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <module>_    sys.exit(load_entry_point('qubesdesktop==4.3.1', 'console_scripts', 'qvm-appmenus')())_             ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 853, in main_    appmenus.appmenus_update(vm, force=args.force)_    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 699, in appmenus_update_    self.appmenus_create(vm, force=force, refresh_cache=False)_    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 319, in appmenus_create_    self._appmenus_create_onedir(_    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~^_        vm, force=force, refresh_cache=refresh_cache, dispvm=False,_        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^_        keep_dispvm=dispvm)_        ^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 343, in _appmenus_create_onedir_    os.makedirs(appmenus_dir)_    ~~~~~~~~~~~^^^^^^^^^^^^^^_  File "<frozen os>", line 228, in makedirs_FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/e2e-l4-n10/apps'_
(qubesd journal tracebacks end)

### end stock-pr1000 1000  [2026-12-12T14:49:58Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-dom0 4.3.53 + #1000</summary>

```
### run pr1000 case 1000  [2026-12-12T14:51:37Z]
qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
d6d6312972782097361bdcc4c8dc148b388d4eeb5c1c2f51187c2b237f5a5a65  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### disposable template e2e-l4-d10 with the single rule drop  [2026-12-12T14:51:41Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### named disposable e2e-l4-n10 right after creation  [2026-12-12T14:51:43Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    -rw-rw-r-- 1 root qubes 166 Dec 12 14:51 /var/lib/qubes/appvms/e2e-l4-n10/firewall.xml

### unnamed disposable from e2e-l4-d10 (qvm-run --dispvm), running  [2026-12-12T14:51:43Z]
    unnamed: disp8223
    -rw-rw-r-- 1 root qubes 166 Dec 12 14:51 /var/lib/qubes/appvms/disp8223/firewall.xml
    PROBE disp8223 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### restart qubesd  [2026-12-12T14:52:40Z]
active

### after qubesd restart  [2026-12-12T14:55:35Z]
  e2e-l4-n10:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disp8223:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### start the named disposable and check enforcement  [2026-12-12T14:55:36Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.38.103/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-n10 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### regression: unfirewalled disposable template -> no firewall.xml for its named disposable  [2026-12-12T14:56:20Z]
    /var/lib/qubes/appvms/e2e-l4-d10z/:
    
    /var/lib/qubes/appvms/e2e-l4-n10z/:
    PROBE e2e-l4-n10z -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### regression: backup + restore of the named disposable  [2026-12-12T14:57:08Z]
backup rc=0
restore rc=2
  restored e2e-l4-n10:
usage: qvm-firewall [--verbose] [--quiet] [--help] [--version] [--reload]
                    [--raw]
                    VMNAME {add,del,list,reset} ...
qvm-firewall: error: no such domain: 'e2e-l4-n10'
(qubesd journal tracebacks end)

### end pr1000 1000  [2026-12-12T14:57:58Z]
```

Full log: `logs/after-pr1000.txt`
</details>

<details><summary>Regression: backup + restore of the named disposable, stock then #1000 (bare metal)</summary>

```

### run stock  [2026-12-12T19:55:50Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
[before backup] e2e-l4-n10b:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
ls: cannot access '/var/lib/qubes/appvms/e2e-l4-n10b/firewall.xml': No such file or directory

backup rc=0
removed: qvm-check: e2e-l4-n10b: non-existent!

-------------+--------+-------------+-------+-------+
        name |   type |    template | netvm | label |
-------------+--------+-------------+-------+-------+
 e2e-l4-n10b | DispVM | e2e-l4-d10b |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
restore rc=0
[after restore] e2e-l4-n10b:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
ls: cannot access '/var/lib/qubes/appvms/e2e-l4-n10b/firewall.xml': No such file or directory

### end stock  [2026-12-12T19:56:13Z]
[swap] 2026-12-12T19:56:13Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr1000/qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
d6d6312972782097361bdcc4c8dc148b388d4eeb5c1c2f51187c2b237f5a5a65  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]

### run pr1000  [2026-12-12T19:56:17Z]
qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch
[before backup] e2e-l4-n10b:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
-rw-rw-r-- 1 root qubes 166 Dec 12 19:56 /var/lib/qubes/appvms/e2e-l4-n10b/firewall.xml

backup rc=0
removed: qvm-check: e2e-l4-n10b: non-existent!

-------------+--------+-------------+-------+-------+
        name |   type |    template | netvm | label |
-------------+--------+-------------+-------+-------+
 e2e-l4-n10b | DispVM | e2e-l4-d10b |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
restore rc=0
[after restore] e2e-l4-n10b:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
-rw-rw-r-- 1 root qubes 166 Dec 12 19:56 /var/lib/qubes/appvms/e2e-l4-n10b/firewall.xml

### end pr1000  [2026-12-12T19:56:38Z]
[swap] 2026-12-12T19:56:38Z before: qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
```

Full log: `logs/regression-backup-restore-baremetal.txt`
</details>

<details><summary>Package swaps (stock -> PR -> stock restored, file hashes)</summary>

```
=== runadmin pr1000 case 1000 2026-12-12T14:37:28Z
[swap] 2026-12-12T14:37:28Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]

[swap] 2026-12-12T14:49:58Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr1000/qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
d6d6312972782097361bdcc4c8dc148b388d4eeb5c1c2f51187c2b237f5a5a65  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
f43d92d3ede0d3ad692490021f7a1384f7486c6b

=== restore stock
[swap] 2026-12-12T14:57:58Z before: qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
=== runadmin done 2026-12-12T14:58:05Z
```

Full log: `logs/package-swaps.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 50ef69c4: https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3166867290 (success).
</details>
