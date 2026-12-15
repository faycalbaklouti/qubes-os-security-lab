### Qubes OS release

R4.4 development: `qubes-core-dom0` built from QubesOS/qubes-core-admin@d6f47cb4 (`main`)

### Brief summary

Deleting a qube's last firewall rule fails on the R4.4 development branch, and so does clearing its notes. Both end with `ProtocolError: expected payload`. If a qube has no firewall rules, `qvm-clone` fails but still leaves a clone with the default accept rule. When such a qube is restored from an R4.3 backup, `qvm-backup-restore` prints `Failed to set firewall` but exits 0. The restored copy also gets the default accept rule.

### Steps to reproduce

Run these in dom0 against a throwaway app qube, called `test-vm` here:

1. `qvm-firewall test-vm reset`
2. `qvm-firewall test-vm del --rule-no 0`
3. `qvm-firewall --raw test-vm list`
4. `qvm-notes --set hello test-vm`
5. `qvm-notes --force --delete test-vm`
6. `qvm-notes --print test-vm`

### Expected behavior

The rule list and the notes are empty afterwards, as they are with `qubes-core-dom0` 4.3.53 on R4.3.

### Actual behavior

Steps 2 and 5 fail, and the rule and the note stay. I renamed the qube and shortened the tracebacks here. The full tracebacks are under Additional information.

```
$ qvm-firewall test-vm del --rule-no 0
Traceback (most recent call last):
[...]
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-firewall --raw test-vm list
action=accept
[exit 0]
```

```
$ qvm-notes --force --delete test-vm
Traceback (most recent call last):
[...]
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-notes --print test-vm
hello
[exit 0]
```

### Additional information

To clear the rules or the notes, the client sends `admin.vm.firewall.Set` or `admin.vm.notes.Set` with an empty payload. Since QubesOS/qubes-core-admin@0843cf91 (merged in QubesOS/qubes-core-admin#751), qubesd rejects empty payloads for both calls.

Fix: QubesOS/qubes-core-admin#1019.

I tested on an R4.3.2 dom0 with only `qubes-core-dom0` replaced by the `main` build. The client stayed at 4.3.36, and client `main` builds both payloads the same way. I checked the rule lists only, not network traffic. See the [test record and raw logs](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set).

<details><summary>Deleting the last rule, clearing the notes, cloning and restoring on the <code>main</code> build, then reading the restored rules on 4.3.53</summary>

The first four blocks ran on the `main` build. The last block reads the rules back after dom0 returned to `qubes-core-dom0` 4.3.53. The test qubes are renamed by role, and the backup paths are shortened. I left out the lines before the first command (install, environment, file checksums and a grep of the two `wants_payload=True` settings). I also left out the section headers and status lines of the test script, the qubesd journal, and the runs and readbacks with the fix. Three firewall checks ran between the first two blocks and are left out too: an empty rule list sent with `qubesd-query`, deleting a rule that isn't the last one, and an invalid rule list. Their output is in `arm-main.txt`. The restore command of the first run lacked the backup path and exited 2, so the restore block comes from a second run with the same build.

Deleting the last rule of `test-vm`, from `arm-main.txt`. The first line lists the installed packages:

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

Clearing the notes of `test-vm`, later in the same run:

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

On 4.3.53, before installing the `main` build, I had emptied the rule list of `src` and backed the qube up (`arm-stock.txt`). Cloning `src` on the `main` build, later in the same run as the first two blocks:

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

Restoring that backup under a new name, in the second run (`restore-main-fix.txt`):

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

Models used: finding by unknown, verification by unknown, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by unknown.

Written with AI assistance.
