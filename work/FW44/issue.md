# qvm-firewall can't delete a qube's last firewall rule on 4.4: admin.vm.firewall.Set rejects an empty rule list [bug:mid]

Template: "Bug report (Markdown template)" (P: default), issueTypeId IT_kwDOAJvXVc4AEsbi

---

### Qubes OS release

Qubes OS 4.4 development: `qubes-core-dom0` built from core-admin `main` at d6f47cb4 (version 4.4.1). Qubes OS 4.3 (`qubes-core-dom0` 4.3.53) is not affected.

### Brief summary

On core-admin `main`, qubesd rejects an empty payload for `admin.vm.firewall.Set` and `admin.vm.notes.Set` with `ProtocolError: expected payload`. An empty payload is how the client asks for an empty firewall rule list (block everything) and empty notes. So on 4.4 you can't delete a qube's last firewall rule, `qvm-notes --delete` always fails, and `qvm-clone` or `qvm-backup-restore` of a qube with no firewall rules leaves the new qube with the default "accept" rule instead.

The cause is "Use correct internal exception" (0843cf91, QubesOS/qubes-core-admin#751), which declares both methods with `wants_payload=True`. Per the `qubes.api.method` docstring that means "will barf on empty payload". `admin.vm.feature.Set` and `admin.vm.property.Set` use `wants_payload=None` for values that may be empty.

### Steps to reproduce

In dom0, with any halted qube (here `test-vm`):

```
qvm-firewall test-vm reset
qvm-firewall test-vm del --rule-no 0
qvm-notes --force --delete test-vm
```

The same at the API level: `qubesd-query -e dom0 admin.vm.firewall.Set test-vm`.

### Expected behavior

As on 4.3: `del` leaves the qube with an empty rule list, so all its traffic is dropped, and `qvm-notes --delete` clears the notes. `qubesd-query` prints `0`.

### Actual behavior

```
$ qvm-firewall test-vm del --rule-no 0
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
$ qvm-firewall --raw test-vm list
action=accept
$ qubesd-query -e dom0 admin.vm.firewall.Set test-vm | tr '\0' ' '
2 ProtocolError  expected payload
```

`qvm-notes --force --delete` fails the same way and the old notes stay.

A qube whose rule list was emptied on 4.3 (for example to cut it off the network) hits the same error when it is cloned or restored on 4.4:

| Action on 4.4 (core-admin `main`) | Result |
|---|---|
| `qvm-clone src new` | fails with `expected payload`, but `new` is left behind with rule `action=accept` |
| `qvm-backup-restore` of a 4.3 backup | prints `Failed to set firewall` and `Failed to set notes`, exits 0, restored qube has rule `action=accept` |

With the empty payload accepted again (the 2-line change below), all of these behave as on 4.3.

### Additional information

Who runs into this: anyone who deletes the last rule with `qvm-firewall del` (qusal's `qvm-wireguard` does `reset` then `del --rule-no 0` before adding its own rules, so it stops with the qube paused and the firewall left at "accept"), `qvm-notes --delete`, Qube Manager's settings when the Notes tab is emptied (calls `set_notes("")`; read from the source, not tried), and clone/restore of qubes that have no rules. Qube Manager's firewall tab always writes at least one rule, so it isn't affected. core-admin-client `main` still sends an empty payload in all of these cases (`qubesadmin/firewall.py` `save_rules()`, `qvm_notes.py` `--delete`), so the client side is unchanged from 4.3.

Fix: `wants_payload=None` for both methods, plus unit tests. PR: QubesOS/qubes-core-admin#<PR>. The handlers already treat an empty payload as an empty rule list and empty notes, as on 4.3.

Tested in a nested Qubes OS 4.3.2 lab (Xen 4.19.6, KSM off in dom0) with only `qubes-core-dom0` swapped: stock 4.3.53, then an RPM built from `main` d6f47cb4, then the same with the fix. The client stayed at `python3-qubesadmin` 4.3.36. Full logs: <PROOF_URL>.

<details><summary>Stock 4.3.53: commands and output</summary>

```
[13:00:08] ##### ARM before: stock qubes-core-dom0 4.3.53
[13:00:08] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:01:12] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active
[13:01:12] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3); KSM run=0
qubes-core-dom0-4.3.53-1.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
1344e996d7a0f63da649912e8464c85812e08acf43b6df73f95bfc4eb3a327e3 /usr/lib/python3.13/site-packages/qubes/api/__init__.py
3796312647b8c48af55c6224f731f3dcb5a1967aa66755d010b7a65de9bc9991 /usr/lib/python3.13/site-packages/qubes/api/admin.py
 @qubes.api.method("admin.vm.firewall.Set", scope="local", write=True)
 async def vm_firewall_set(self, untrusted_payload):
 @qubes.api.method("admin.vm.notes.Set", scope="local", write=True)
 async def vm_notes_set(self, untrusted_payload):
 """Set qube notes"""
--- 1. delete the only firewall rule (qusal qvm-wireguard does reset + del --rule-no 0)
$ qvm-firewall e2e-fw44-a reset
[exit 0]
$ qvm-firewall e2e-fw44-a list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[exit 0]
$ qvm-firewall e2e-fw44-a del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
--- 2. the same at the Admin API level: empty rule list
$ qubesd-query -e dom0 admin.vm.firewall.Set e2e-fw44-a
0 [exit 0]
--- 3. regression: deleting a rule that is not the last one
$ qvm-firewall e2e-fw44-a reset
[exit 0]
$ qvm-firewall e2e-fw44-a add drop
[exit 0]
$ qvm-firewall e2e-fw44-a del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-a list
action=drop
[exit 0]
--- 4. regression: invalid rules are still rejected
$ printf 'action=accept\nbogus\n' | qubesd-query dom0 admin.vm.firewall.Set e2e-fw44-a
[exit 0]
$ qvm-firewall --raw e2e-fw44-a list
action=drop
[exit 0]
--- 5. same root cause: clearing qube notes
$ qvm-notes --set hello e2e-fw44-a
[exit 0]
$ qvm-notes --force --delete e2e-fw44-a
[exit 0]
$ qvm-notes --print e2e-fw44-a

[exit 0]
--- setup: leave e2e-fw44-a with an empty rule list and back it up (4.3 format)
$ qvm-firewall e2e-fw44-a reset
[exit 0]
$ qvm-firewall e2e-fw44-a del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
$ qvm-backup -y -p /root/e2e/fw44/bk.pass /root/e2e/fw44/bk e2e-fw44-a

Making a backup... 140.84%
Making a backup... 2000.00%
Making a backup... 2005.35%
Making a backup... 2009.52%
Making a backup... 2012.60%
Making a backup... 2100.00%------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
       e2e-fw44-a |           VM |      4.0 KiB |
------------------+--------------+--------------+
      Total size: |                     4.0 KiB |
------------------+--------------+--------------+
VMs not selected for backup:



[exit 0]
total 68
drwxr-xr-x 2 root root  4096 Dec 12 13:01 .
drwxr-xr-x 4 root root  4096 Dec 12 13:01 ..
-rw-r--r-- 1 root root 61440 Dec 12 13:04 qubes-2026-12-12T130132
```
</details>

<details><summary>core-admin main d6f47cb4: commands and output (delete, API call, notes, clone)</summary>

```
[13:04:12] ##### ARM after: core-admin main d6f47cb4
[13:04:12] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:05:29] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active
[13:05:30] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3); KSM run=0
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
0e39e605ea4c0f94f959be9dc963e62a2fe52b256beb770e648f50569b4df51b /usr/lib/python3.13/site-packages/qubes/api/__init__.py
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
 "admin.vm.firewall.Set",
 wants_payload=True,
 "admin.vm.notes.Set",
 wants_payload=True,
--- 1. delete the only firewall rule (qusal qvm-wireguard does reset + del --rule-no 0)
$ qvm-firewall e2e-fw44-b reset
[exit 0]
$ qvm-firewall e2e-fw44-b list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[exit 0]
$ qvm-firewall e2e-fw44-b del --rule-no 0
Traceback (most recent call last):
  File "/usr/bin/qvm-firewall", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_firewall.py", line 206, in main
    rules_del(vm, args)
    ~~~~~~~~~^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_firewall.py", line 195, in rules_del
    vm.firewall.save_rules()
    ~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/firewall.py", line 454, in save_rules
    self.vm.qubesd_call(None, 'admin.vm.firewall.Set',
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload=(''.join('{}\n'.format(rule.rule)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            for rule in rules)).encode('ascii'))
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-firewall --raw e2e-fw44-b list
action=accept
[exit 0]
--- 2. the same at the Admin API level: empty rule list
$ qubesd-query -e dom0 admin.vm.firewall.Set e2e-fw44-b
2 ProtocolError  expected payload [exit 0]
--- 3. regression: deleting a rule that is not the last one
$ qvm-firewall e2e-fw44-b reset
[exit 0]
$ qvm-firewall e2e-fw44-b add drop
[exit 0]
$ qvm-firewall e2e-fw44-b del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-b list
action=drop
[exit 0]
--- 4. regression: invalid rules are still rejected
$ printf 'action=accept\nbogus\n' | qubesd-query dom0 admin.vm.firewall.Set e2e-fw44-b
[exit 0]
$ qvm-firewall --raw e2e-fw44-b list
action=drop
[exit 0]
--- 5. same root cause: clearing qube notes
$ qvm-notes --set hello e2e-fw44-b
[exit 0]
$ qvm-notes --force --delete e2e-fw44-b
Traceback (most recent call last):
  File "/usr/bin/qvm-notes", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_notes.py", line 198, in main
    qube.set_notes("")
    ~~~~~~~~~~~~~~^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 503, in set_notes
    self.qubesd_call(
    ~~~~~~~~~~~~~~~~^
        self._method_dest,
        ^^^^^^^^^^^^^^^^^^
        "admin.vm.notes.Set",
        ^^^^^^^^^^^^^^^^^^^^^
        payload=str(notes).encode(encoding="utf-8"),
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-notes --print e2e-fw44-b
hello
[exit 0]
--- 6. qvm-clone of e2e-fw44-a, whose rule list is empty (set on 4.3)
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
$ qvm-clone e2e-fw44-a e2e-fw44-c
Traceback (most recent call last):
  File "/usr/bin/qvm-clone", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_clone.py", line 80, in main
    app.clone_vm(src_vm, new_name, new_cls=args.cls, pool=pool, pools=pools,
    ~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
                 ignore_errors=args.ignore_errors)
                 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 535, in clone_vm
    dst_vm.firewall.save_rules(src_vm.firewall.rules)
    ~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/firewall.py", line 454, in save_rules
    self.vm.qubesd_call(None, 'admin.vm.firewall.Set',
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload=(''.join('{}\n'.format(rule.rule)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            for rule in rules)).encode('ascii'))
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-check e2e-fw44-c
qvm-check: e2e-fw44-c: exists
[exit 0]
$ qvm-firewall --raw e2e-fw44-c list
action=accept
[exit 0]
$ qvm-remove -f e2e-fw44-c
[exit 0]
--- 7. restore the 4.3 backup of e2e-fw44-a (empty rule list) under a new name
ls: cannot access '/root/e2e/fw44/bk/qubes-backup-*': No such file or directory
$ qvm-backup-restore -y -p /root/e2e/fw44/bk.pass --rename-conflicting
usage: qvm-backup-restore [--verbose] [--quiet] [--help] [--version]
                          [--verify-only] [--skip-broken] [--ignore-missing]
                          [--skip-conflicting] [--rename-conflicting]
                          [-x EXCLUDE] [--skip-dom0-home]
                          [--ignore-username-mismatch] [--ignore-size-limit]
                          [--compression-filter COMPRESSION] [-d APPVM]
                          [-p PASS_FILE] [--auto-close]
                          [--location-is-service] [--paranoid-mode]
                          backup_location [vms ...]
qvm-backup-restore: error: the following arguments are required: backup_location
[exit 2]
restored as: <none>
--- qubesd journal
2026-12-12T13:05:33+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:05:37+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:05:48+00:00 dom0 qubesd[60534]: ERROR app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 20 bytes due to 'unhandled exception'
2026-12-12T13:05:54+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.notes.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:06:15+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-c') with payload of 0 bytes due to ProtocolError('expected payload')
```
</details>

<details><summary>core-admin main d6f47cb4: restoring the 4.3 backup</summary>

```
[13:17:10] ##### ARM after: core-admin main d6f47cb4
[13:17:10] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:18:00] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active
[13:18:00] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3); KSM run=0
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
0e39e605ea4c0f94f959be9dc963e62a2fe52b256beb770e648f50569b4df51b /usr/lib/python3.13/site-packages/qubes/api/__init__.py
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
 "admin.vm.firewall.Set",
 wants_payload=True,
 "admin.vm.notes.Set",
 wants_payload=True,
--- 7. restore the 4.3 backup of e2e-fw44-a (empty rule list) under a new name
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
$ echo y | qvm-backup-restore -p /root/e2e/fw44/bk.pass --rename-conflicting /root/e2e/fw44/bk/qubes-2026-12-12T130132
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-fw44-a...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

       name |  type |       template | netvm | label |
 e2e-fw44-a | AppVM | debian-13-xfce |     - |   red | <-- Will be renamed to 'e2e-fw44-a-1'

e2e-fw44-a-1: Failed to set firewall
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py", line 55, in handle_firewall_xml
    vm.firewall.rules = rules
    ^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/firewall.py", line 445, in rules
    self.save_rules(value)
    ~~~~~~~~~~~~~~~^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/firewall.py", line 454, in save_rules
    self.vm.qubesd_call(None, 'admin.vm.firewall.Set',
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload=(''.join('{}\n'.format(rule.rule)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            for rule in rules)).encode('ascii'))
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.ProtocolError: expected payload
e2e-fw44-a-1: Failed to set notes
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py", line 62, in handle_notes_txt
    vm.set_notes(stream.read().decode())
    ~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 503, in set_notes
    self.qubesd_call(
    ~~~~~~~~~~~~~~~~^
        self._method_dest,
        ^^^^^^^^^^^^^^^^^^
        "admin.vm.notes.Set",
        ^^^^^^^^^^^^^^^^^^^^^
        payload=str(notes).encode(encoding="utf-8"),
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.ProtocolError: expected payload
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]
restored as: <none>
2026-12-12T13:23:56+00:00 dom0 qubesd[68181]: WARNING app[68181]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-a-1') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:23:57+00:00 dom0 qubesd[68181]: WARNING app[68181]: failed call b'admin.vm.notes.Set'+b'' (b'dom0' → b'e2e-fw44-a-1') with payload of 0 bytes due to ProtocolError('expected payload')
```

Firewall of the restored qubes, read afterwards on stock 4.3.53 (`e2e-fw44-a` is the source, `-1` was restored by `main`, `-2` by `main` with the fix). The `restored as: <none>` line above is a bug in my test script's name match, not in Qubes.

```
$ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
$ qvm-firewall --raw e2e-fw44-a-1 list
action=accept
[exit 0]
$ qvm-firewall --raw e2e-fw44-a-2 list
[exit 0]
```
</details>

Written with AI assistance.
