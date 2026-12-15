`qvm-remove` crashes with a traceback when it removes several qubes and a later one is still in use, instead of saying where that qube is used (QubesOS/qubes-issues#10926). The traceback ends in `QubesVM.klass`:

```
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
AssertionError
```

Called on dom0, `admin.vm.List` lists all qubes, but `klass` expects a one-line reply. That only matters for a dom0 object created while the qube list cache is empty. In qvm-remove the first removal clears the cache, `vm_dependencies()` then gets a new dom0 object as the value of `default_guivm`, and the next `refresh_cache()` reads its `klass`. A shorter reproducer on 4.3.36 is `python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'`, which fails the same way. This change makes `klass` take the qube's own line from the reply, so nothing changes for other qubes.

Tested on Qubes OS 4.3.2 (nested lab, KSM on at L0) with the stock 4.3.36 RPMs, the newest in current and current-testing, and with 4.3.36 plus this commit built and installed as RPMs. The PR is against `main`, whose packages don't install on R4.3, so the live test used this commit on top of `v4.3.36`, where it applies unchanged.

| | 4.3.36 | 4.3.36 + this commit |
|---|---|---|
| `qvm-remove e2e-if1-t1 e2e-if1-t2`, t2 is `default_template` | t1 removed, then the `AssertionError` traceback | t1 removed, then `VM e2e-if1-t2 cannot be removed. It is in use as: - global property default_template` |
| the same, t2 being the template of a qube | `AssertionError` traceback | `- template for e2e-if1-app` |
| `get_blind("dom0").klass` | `AssertionError` | `AdminVM` |

Normal removals, removing a single in-use qube, `klass` of other qubes and of a missing qube, `qvm-ls` and `qvm-prefs dom0 klass` print the same before and after. The new `test_021_klass_dom0` fails without the fix. In a Fedora 41 container the rest of the suite fails the same 12 tests with and without this commit (tests that need `qvm-appmenus` or `rpmbuild`), and pylint reports nothing new. Not tested: a management qube or GUI domain with a restricted `admin.vm.List` policy. If dom0 were missing from that reply, `klass` on dom0 would now raise `KeyError` instead of `AssertionError`.

Full logs, scripts and package hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/651eb7a3aaf4cdb2106832c8966100b1c9e38202/proofs/QubesOS__qubes-core-admin-client__vm-klass-dom0/README.md

<details><summary>Before: 4.3.36-1.fc41 (stock), the issue's steps</summary>

```
### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-12T23:50:12Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
$ qubes-prefs default_template e2e-if1-t2
$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
e2e-if1-t1|TemplateVM
e2e-if1-t2|TemplateVM
$ qvm-remove e2e-if1-t1 e2e-if1-t2      # answering y
  e2e-if1-t1
  e2e-if1-t2
Are you sure? [y/N] This will completely remove the selected VM(s)...
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_remove.py", line 71, in main
    del args.app.domains[vm.name]
        ~~~~~~~~~~~~~~~~^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 147, in __delitem__
    self.app.qubesd_call(key, "admin.vm.Remove")
    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMInUseError: Domain is in use: 'e2e-if1-t2';  see 'journalctl -u qubesd -e' in dom0 for details

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/usr/bin/qvm-remove", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_remove.py", line 73, in main
    dependencies = qubesadmin.utils.vm_dependencies(vm.app, vm)
  File "/usr/lib/python3.13/site-packages/qubesadmin/utils.py", line 170, in vm_dependencies
    for vm in app.domains:
              ^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 151, in __iter__
    self.refresh_cache()
    ~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 95, in refresh_cache
    elif vm.klass != self._vm_list[vm.name]["class"]:
         ^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
[exit status 1]
$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
usage: qvm-ls [--verbose] [--quiet] [--help] [--version] [--all]
              [--exclude EXCLUDE] [--format FORMAT] [--fields FIELD,...]
              [--tree] [--raw-data] [--raw-list] [--disk] [--network]
              [--kernel] [--help-formats] [--help-columns]
              [--class CLASS [CLASS ...]] [--label LABEL [LABEL ...]]
              [--tags TAG [TAG ...]] [--exclude-tags TAG [TAG ...]]
              [--running] [--paused] [--halted]
              [--template-source TEMPLATE [TEMPLATE ...]]
              [--netvm-is NETVM [NETVM ...]] [--internal <y|n>]
              [--servicevm <y|n>] [--pending-update]
              [--features FEATURE=VALUE [FEATURE=VALUE ...]]
              [--prefs PREFERENCE=VALUE [PREFERENCE=VALUE ...]]
              [--sort COLUMN] [--reverse] [--ignore-case] [--spinner]
              [--no-spinner]
              [VMNAME ...]
qvm-ls: error: no such domain: 'e2e-if1-t1'
[exit status 2]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'
Traceback (most recent call last):
  File "<string>", line 1, in <module>
    import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)
                             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
[exit status 1]
# same crash when the second template is in use by a qube instead of a global property
$ qvm-remove -f e2e-if1-t3 e2e-if1-t4
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_remove.py", line 71, in main
    del args.app.domains[vm.name]
        ~~~~~~~~~~~~~~~~^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 147, in __delitem__
    self.app.qubesd_call(key, "admin.vm.Remove")
    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMInUseError: Domain is in use: 'e2e-if1-t4';  see 'journalctl -u qubesd -e' in dom0 for details

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/usr/bin/qvm-remove", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_remove.py", line 73, in main
    dependencies = qubesadmin.utils.vm_dependencies(vm.app, vm)
  File "/usr/lib/python3.13/site-packages/qubesadmin/utils.py", line 170, in vm_dependencies
    for vm in app.domains:
              ^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 151, in __iter__
    self.refresh_cache()
    ~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 95, in refresh_cache
    elif vm.klass != self._vm_list[vm.name]["class"]:
         ^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
[exit status 1]
```
</details>

<details><summary>After: 4.3.36 + this commit (4.3.36-1.if1klass.fc41), same steps</summary>

```
### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:01:02Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
installed before:
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm -V before: clean
3e0b99825b84229fa4758be4e4f19eefb50f08fba9f5bb36f36d5dca1bb3242c  python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch.rpm
cd6384261ba7deb326a04d7ca0c2340a602d017ad66d791a46abd220e45aca92  qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.if1klass.f########################################
qubes-core-admin-client-4.3.36-1.if1kl########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
rpm -U rc=0
installed after:
qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
rpm -V after: clean

### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:01:08Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
$ qubes-prefs default_template e2e-if1-t2
$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
e2e-if1-t1|TemplateVM
e2e-if1-t2|TemplateVM
$ qvm-remove e2e-if1-t1 e2e-if1-t2      # answering y
  e2e-if1-t1
  e2e-if1-t2
Are you sure? [y/N] This will completely remove the selected VM(s)...
VM e2e-if1-t2 cannot be removed. It is in use as:
 - global property default_template
qvm-remove: error: Domain is in use: 'e2e-if1-t2';  see 'journalctl -u qubesd -e' in dom0 for details
[exit status 1]
$ qvm-ls --raw-data --fields NAME,CLASS e2e-if1-t1 e2e-if1-t2
usage: qvm-ls [--verbose] [--quiet] [--help] [--version] [--all]
              [--exclude EXCLUDE] [--format FORMAT] [--fields FIELD,...]
              [--tree] [--raw-data] [--raw-list] [--disk] [--network]
              [--kernel] [--help-formats] [--help-columns]
              [--class CLASS [CLASS ...]] [--label LABEL [LABEL ...]]
              [--tags TAG [TAG ...]] [--exclude-tags TAG [TAG ...]]
              [--running] [--paused] [--halted]
              [--template-source TEMPLATE [TEMPLATE ...]]
              [--netvm-is NETVM [NETVM ...]] [--internal <y|n>]
              [--servicevm <y|n>] [--pending-update]
              [--features FEATURE=VALUE [FEATURE=VALUE ...]]
              [--prefs PREFERENCE=VALUE [PREFERENCE=VALUE ...]]
              [--sort COLUMN] [--reverse] [--ignore-case] [--spinner]
              [--no-spinner]
              [VMNAME ...]
qvm-ls: error: no such domain: 'e2e-if1-t1'
[exit status 2]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'
AdminVM
[exit status 0]
# same crash when the second template is in use by a qube instead of a global property
$ qvm-remove -f e2e-if1-t3 e2e-if1-t4
VM e2e-if1-t4 cannot be removed. It is in use as:
 - template for e2e-if1-app
qvm-remove: error: Domain is in use: 'e2e-if1-t4';  see 'journalctl -u qubesd -e' in dom0 for details
[exit status 1]
```
</details>

<details><summary>Regression checks, unit tests and lint</summary>

```
### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:01:25Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
$ qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-r1
[exit status 0]
$ qvm-remove -f e2e-if1-r1
[exit status 0]
$ qvm-check e2e-if1-r1
qvm-check: e2e-if1-r1: non-existent!
[exit status 1]
$ qvm-remove -f e2e-if1-t2      # in use as default_template, nothing removed before it in this run
VM e2e-if1-t2 cannot be removed. It is in use as:
 - global property default_template
qvm-remove: error: Domain is in use: 'e2e-if1-t2';  see 'journalctl -u qubesd -e' in dom0 for details
[exit status 1]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("work").klass)'
AppVM
[exit status 0]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("sys-firewall").klass)'
DispVM
[exit status 0]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'
AdminVM
[exit status 0]
$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("e2e-if1-nosuch").klass)'
qubesadmin.exc.QubesVMNotFoundError: No such domain: 'e2e-if1-nosuch'
[exit status 1]
$ qvm-ls --raw-data --fields NAME,CLASS,STATE dom0 sys-firewall work
dom0|AdminVM|Running
sys-firewall|DispVM|Running
work|AppVM|Halted
[exit status 0]
$ qvm-prefs dom0 klass
AdminVM
[exit status 0]

$ diff regression-before-stock.log regression-after-fix.log
1,3c1,3
< ### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-12T23:59:38Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
< qubes-core-admin-client-4.3.36-1.fc41.noarch
< python3-qubesadmin-4.3.36-1.fc41.noarch
---
> ### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:01:25Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
> qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
> python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
23,24c23,24
< AssertionError
< [exit status 1]
---
> AdminVM
> [exit status 0]
```

```
FAIL: test_021_klass_dom0 (qubesadmin.tests.vm.properties.TC_01_SpecialCases.test_021_klass_dom0)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/t1-main-plus-klass-test/qubesadmin/tests/vm/properties.py", line 343, in test_021_klass_dom0
    self.assertEqual(vm.klass, "AdminVM")
                     ^^^^^^^^
  File "/w/t1-main-plus-klass-test/qubesadmin/vm/__init__.py", line 510, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
```

New test on main with only the test added: FAIL (above). On the PR head 3fbec7c and the 4.3 backport: ok.
Full run-tests in a Fedora 41 container: main 9bd168a and the PR head both "Ran 893 tests ... FAILED (failures=11, errors=1, skipped=25, expected failures=2)", the same 12 tests (qvm-clone appmenus and template import tests that need tools the container lacks).
pylint 4.2.0 (as in CI), mypy 2.4.1, black 26.12.0: nothing new compared with main.
</details>

Fixes QubesOS/qubes-issues#10926

Written with AI assistance.
