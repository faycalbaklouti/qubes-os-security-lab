### Qubes OS release

Qubes OS 4.4 development: `qubes-core-dom0` built from core-admin `main` at d6f47cb4. Qubes OS 4.3 (`qubes-core-dom0` 4.3.53) is not affected.

### Brief summary

On core-admin `main`, qubesd rejects an empty payload for `admin.vm.firewall.Set` and `admin.vm.notes.Set` with `ProtocolError: expected payload`. An empty payload is how the client asks for an empty firewall rule list (drop everything) and for empty notes. So you can't delete a qube's last firewall rule, `qvm-notes --delete` always fails, and `qvm-clone` or `qvm-backup-restore` of a qube with no firewall rules gives the new qube the default `action=accept` rule.

Both methods are declared with `wants_payload=True` since 0843cf91 (QubesOS/qubes-core-admin#751). The `qubes.api.method` docstring says that "will barf on empty payload". `admin.vm.feature.Set` and `admin.vm.property.Set` use `wants_payload=None` for values that may be empty. A review on QubesOS/qubes-core-admin#881 makes the same point for another setter: `wants_payload` can't be `True` there "to allow empty value such as `b""`".

### Steps to reproduce

In dom0, with any qube (here `test-vm`):

```
qvm-firewall test-vm reset
qvm-firewall test-vm del --rule-no 0
qvm-notes --force --delete test-vm
```

Or at the API level: `qubesd-query -e dom0 admin.vm.firewall.Set test-vm`.

### Expected behavior

As on 4.3: `del` leaves the qube with an empty rule list, `qvm-notes --delete` clears the notes, and `qubesd-query` prints `0`.

### Actual behavior

```
$ qvm-firewall test-vm del --rule-no 0
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
$ qvm-firewall --raw test-vm list
action=accept
$ qubesd-query -e dom0 admin.vm.firewall.Set test-vm
2 ProtocolError  expected payload
```

`qvm-notes --force --delete` fails the same way and the notes stay.

A qube whose rule list was emptied on 4.3 runs into the same error when it is cloned or restored:

| Action on `main` | Result |
|---|---|
| `qvm-clone src new` | exit 1 with `expected payload`, but `new` is created with rule `action=accept` |
| `qvm-backup-restore` of a 4.3 backup of `src` | prints `Failed to set firewall` and `Failed to set notes`, exits 0, restored qube has rule `action=accept` |

qubesd logs each of these as `failed call b'admin.vm.firewall.Set'+b'' ... with payload of 0 bytes due to ProtocolError('expected payload')`.

### Additional information

Who runs into it: `qvm-firewall del` of the last rule, `qvm-notes --delete`, and clone or restore of a qube with no rules. qusal's `qvm-wireguard` runs `reset` then `del --rule-no 0` under `set -eu`, so it would stop after the reset with the qube paused and the rule list at "accept". Qube Manager's Notes tab calls `set_notes("")` when emptied. Those last two are read from the source, not run. Qube Manager's firewall tab always writes at least one rule, so it isn't affected. core-admin-client `main` still sends an empty payload in all these cases, so the client is unchanged from 4.3.

Fix: QubesOS/qubes-core-admin#<PR> sets `wants_payload=None` for both methods and adds unit tests. The handlers already treat an empty payload as an empty rule list and empty notes, as on 4.3.

Tested in a nested Qubes OS 4.3.2 lab (Xen 4.19.6, KSM off in dom0) with only `qubes-core-dom0` swapped: stock 4.3.53, an RPM built from `main` d6f47cb4, and the same with the fix. Not covered: real hardware, Qube Manager's Notes tab, the Salt `qvm.firewall` state, qusal, and actual network traffic (the test qube had no netvm, so the accept rule is shown in the rule list only). Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md

<details><summary>main d6f47cb4 RPM: commands and output</summary>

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
--- qubesd journal
2026-12-12T13:05:33+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:05:37+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:05:48+00:00 dom0 qubesd[60534]: ERROR app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 20 bytes due to 'unhandled exception'
2026-12-12T13:05:54+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.notes.Set'+b'' (b'dom0' → b'e2e-fw44-b') with payload of 0 bytes due to ProtocolError('expected payload')
2026-12-12T13:06:15+00:00 dom0 qubesd[60534]: WARNING app[60534]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-c') with payload of 0 bytes due to ProtocolError('expected payload')

# restore, run separately at 13:17 with the same main RPM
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
</details>

Written with AI assistance.
