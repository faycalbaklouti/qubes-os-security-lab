# api/admin: allow an empty payload for firewall.Set and notes.Set [bug:mid]

---

On `main`, deleting a qube's last firewall rule fails with `ProtocolError: expected payload`, and so do `qvm-notes --delete` and clone/restore of a qube with no firewall rules. 0843cf91 declared `admin.vm.firewall.Set` and `admin.vm.notes.Set` with `wants_payload=True`, which rejects an empty payload, but an empty payload is a valid request for both: an empty rule list (drop everything) and empty notes.

This switches both to `wants_payload=None`, as `admin.vm.feature.Set` and `admin.vm.property.Set` already do. The handlers were not changed and treat an empty payload as they did on 4.3. Invalid rules are still rejected. 4.3 is not affected.

Fixes QubesOS/qubes-issues#<ISSUE>

Tested in a nested Qubes OS 4.3.2 lab (Xen 4.19.6) with `qubes-core-dom0` RPMs built from `main` d6f47cb4 with and without this commit (client `python3-qubesadmin` 4.3.36):

| Scenario | `main` | `main` + this PR |
|---|---|---|
| `qvm-firewall VM reset; qvm-firewall VM del --rule-no 0` | `ProtocolError: expected payload`, rule stays `action=accept` | empty rule list |
| `qvm-notes --force --delete VM` | `ProtocolError: expected payload` | notes cleared |
| `qvm-clone` of a qube with no rules | fails, clone left with `action=accept` | clone has no rules |
| restore of a 4.3 backup of that qube | `Failed to set firewall`, restored qube has `action=accept` | restored qube has no rules |
| deleting a non-last rule, rejecting a bad rule | works | works |

The bad-rule call (`action=accept\nbogus\n`) gets an empty response on stock 4.3, `main` and this PR alike: qubesd logs it as an unhandled exception, which this PR doesn't touch, and the rule list stays unchanged.

Unit tests: `test_580a_firewall_set_empty` and the new empty-note case in `test_notes_set` fail on `main` and pass with this commit; the rest of `qubes/tests/api_admin.py` and `qubes/tests/api.py` give the same result on both. Raw logs: <PROOF_URL>.

<details><summary>Before: main d6f47cb4 RPM</summary>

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

<details><summary>After: main d6f47cb4 + this PR, RPM (includes the regression checks 3 and 4)</summary>

```
[13:07:14] ##### ARM fix: core-admin main d6f47cb4 + wants_payload=None for firewall.Set and notes.Set
[13:07:14] installing qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch.rpm
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[13:08:03] now: qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch; qubesd=active
[13:08:03] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3); KSM run=0
qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
0e39e605ea4c0f94f959be9dc963e62a2fe52b256beb770e648f50569b4df51b /usr/lib/python3.13/site-packages/qubes/api/__init__.py
6de92912346e9485fd24a4a3dcaf21a1b35723a0d00dc3e16c4a06046677bc95 /usr/lib/python3.13/site-packages/qubes/api/admin.py
 "admin.vm.firewall.Set",
 wants_payload=None,
 "admin.vm.notes.Set",
 wants_payload=None,
--- 1. delete the only firewall rule (qusal qvm-wireguard does reset + del --rule-no 0)
$ qvm-firewall e2e-fw44-d reset
[exit 0]
$ qvm-firewall e2e-fw44-d list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[exit 0]
$ qvm-firewall e2e-fw44-d del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-d list
[exit 0]
--- 2. the same at the Admin API level: empty rule list
$ qubesd-query -e dom0 admin.vm.firewall.Set e2e-fw44-d
0 [exit 0]
--- 3. regression: deleting a rule that is not the last one
$ qvm-firewall e2e-fw44-d reset
[exit 0]
$ qvm-firewall e2e-fw44-d add drop
[exit 0]
$ qvm-firewall e2e-fw44-d del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-d list
action=drop
[exit 0]
--- 4. regression: invalid rules are still rejected
$ printf 'action=accept\nbogus\n' | qubesd-query dom0 admin.vm.firewall.Set e2e-fw44-d
[exit 0]
$ qvm-firewall --raw e2e-fw44-d list
action=drop
[exit 0]
--- 5. same root cause: clearing qube notes
$ qvm-notes --set hello e2e-fw44-d
[exit 0]
$ qvm-notes --force --delete e2e-fw44-d
[exit 0]
$ qvm-notes --print e2e-fw44-d

[exit 0]
--- 6. qvm-clone of e2e-fw44-a, whose rule list is empty (set on 4.3)
$ qvm-firewall --raw e2e-fw44-a list
[exit 0]
$ qvm-clone e2e-fw44-a e2e-fw44-c
e2e-fw44-c: Cloning private volume
[exit 0]
$ qvm-check e2e-fw44-c
qvm-check: e2e-fw44-c: exists
[exit 0]
$ qvm-firewall --raw e2e-fw44-c list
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
2026-12-12T13:08:16+00:00 dom0 qubesd[62725]: ERROR app[62725]: failed call b'admin.vm.firewall.Set'+b'' (b'dom0' → b'e2e-fw44-d') with payload of 20 bytes due to 'unhandled exception'
[13:09:53] ##### done
```
</details>

<details><summary>After: restoring the 4.3 backup with this PR</summary>

```
[13:24:03] ##### ARM fix: main d6f47cb4 + fix
[13:24:03] installing qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch.rpm
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[13:25:11] now: qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch; qubesd=active
[13:25:12] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3); KSM run=0
qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
0e39e605ea4c0f94f959be9dc963e62a2fe52b256beb770e648f50569b4df51b /usr/lib/python3.13/site-packages/qubes/api/__init__.py
6de92912346e9485fd24a4a3dcaf21a1b35723a0d00dc3e16c4a06046677bc95 /usr/lib/python3.13/site-packages/qubes/api/admin.py
 "admin.vm.firewall.Set",
 wants_payload=None,
 "admin.vm.notes.Set",
 wants_payload=None,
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
 e2e-fw44-a | AppVM | debian-13-xfce |     - |   red | <-- Will be renamed to 'e2e-fw44-a-2'

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]
restored as: <none>
[13:32:14] ##### done
```

Restored qube's rules, read afterwards (`e2e-fw44-a-2`): none, same as the source. With `main` the restored `e2e-fw44-a-1` had `action=accept`.
</details>

<details><summary>Unit tests (pytest, Python 3.12; new tests added to release4.3, main and main + this commit)</summary>

```
### core-admin-r43: 271eeb6a version 4.3.54; uncommitted:  1 file changed, 11 insertions(+)
qubes/tests/api_admin.py::TC_00_VMs::test_580_firewall_set_simple PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_580a_firewall_set_empty PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_581_firewall_set_multi PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_582_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_583_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_584_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_585_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_586_firewall_set_invalid_comment PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_notes_set PASSED
================= 9 passed, 265 deselected, 1 warning in 1.32s =================
### core-admin-main: d6f47cb4 Merge remote-tracking branch 'origin/pr/925'; uncommitted:  1 file changed, 19 insertions(+)
qubes/tests/api_admin.py::TC_00_VMs::test_580_firewall_set_simple PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_580a_firewall_set_empty FAILED
qubes/tests/api_admin.py::TC_00_VMs::test_581_firewall_set_multi PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_582_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_583_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_584_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_585_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_586_firewall_set_invalid_comment PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_notes_set FAILED
E               qubes.exc.ProtocolError: expected payload
E               qubes.exc.ProtocolError: expected payload
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_580a_firewall_set_empty - qu...
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
============ 2 failed, 7 passed, 295 deselected, 1 warning in 0.98s ============
### core-admin-fix: 00b00ed5 api/admin: allow an empty payload for firewall.Set and notes.; uncommitted: 
qubes/tests/api_admin.py::TC_00_VMs::test_580_firewall_set_simple PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_580a_firewall_set_empty PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_581_firewall_set_multi PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_582_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_583_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_584_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_585_firewall_set_invalid PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_586_firewall_set_invalid_comment PASSED
qubes/tests/api_admin.py::TC_00_VMs::test_notes_set PASSED
================= 9 passed, 295 deselected, 1 warning in 0.77s =================

# full qubes/tests/api_admin.py + qubes/tests/api.py
main d6f47cb4 + new tests: 36 failed, 282 passed, 5 skipped
main + this commit:        34 failed, 284 passed, 5 skipped
only failing on main: test_580a_firewall_set_empty, test_notes_set
the 34 other failures are the same on both: the device tests need the
"testclass" device entry point, which the test host doesn't register.
```
</details>

Written with AI assistance.
