<details><summary>The run with the <code>main</code> build: commands and complete output (test qubes renamed test-vm, src, src-clone and src-1, backup paths shortened; install lines, journal lines, the test script's status lines and the checks for the fix left out)</summary>

Deleting the last rule of `test-vm`, from `arm-main.txt` (the first line lists the installed packages):

```
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch
$ qvm-firewall test-vm reset
[exit 0]
$ qvm-firewall test-vm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[exit 0]
$ qvm-firewall test-vm del --rule-no 0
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
$ qvm-firewall --raw test-vm list
action=accept
[exit 0]
```

Clearing the notes of `test-vm`, later in the same run, after Admin API and regression checks for the fix that don't touch the notes:

```
$ qvm-notes --set hello test-vm
[exit 0]
$ qvm-notes --force --delete test-vm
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
$ qvm-notes --print test-vm
hello
[exit 0]
```

Cloning `src`, whose rule list was emptied on 4.3.53 and backed up there before the `main` build was installed:

```
$ qvm-firewall --raw src list
[exit 0]
$ qvm-clone src src-clone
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
$ qvm-check src-clone
qvm-check: src-clone: exists
[exit 0]
$ qvm-firewall --raw src-clone list
action=accept
[exit 0]
$ qvm-remove -f src-clone
[exit 0]
```

Restoring the 4.3.53 backup of `src` under a new name, from `restore-main-fix.txt` (a second run with the same `main` build):

```
$ qvm-firewall --raw src list
[exit 0]
$ echo y | qvm-backup-restore -p bk.pass --rename-conflicting bk/qubes-2026-12-12T130132
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring src...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

       name |  type |       template | netvm | label |
        src | AppVM | debian-13-xfce |     - |   red | <-- Will be renamed to 'src-1'

src-1: Failed to set firewall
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
src-1: Failed to set notes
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
```

Read afterwards, with dom0 back on `qubes-core-dom0` 4.3.53, from `restore-check.txt`:

```
$ qvm-firewall --raw src list
[exit 0]
$ qvm-firewall --raw src-1 list
action=accept
[exit 0]
```

</details>
