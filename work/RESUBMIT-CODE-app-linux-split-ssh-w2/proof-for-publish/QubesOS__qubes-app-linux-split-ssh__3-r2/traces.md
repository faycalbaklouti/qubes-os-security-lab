<details>
<summary>Before: shipped 1.1.0, Fedora 44 with SELinux enforcing, repository tests</summary>

```text
## tests: template fedora-44-xfce, package in the template: stock qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2026-12-15T12:19:29Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -vsplitssh.tests/TC_00_Direct_fedora-44-xfce
started
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_000_agent_holds_key ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_010_cli_list ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_020_forwarded_list_matches_vault ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_030_forwarded_sign ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_040_private_key_stays_in_vault ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_050_cli_reload ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_060_cli_add_passthrough ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_070_cli_rejects_bad_agent ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options ... FAIL
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 265, in test_080_agent_applies_add_options
    self.assertNotEqual(ret, 0, "the agent signed without confirmation")
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 0 == 0 : the agent signed without confirmation

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 10 tests in 1582.209s

FAILED (failures=2)
(exit 1)
## tests done 2026-12-15T12:45:55Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>

<details>
<summary>After: this PR, Fedora 44, repository tests</summary>

```text
## tests: template fedora-44-xfce, package in the template: fix qubes-split-ssh-1.1.0-1.fix.fc44.noarch.rpm 2026-12-15T13:34:54Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -vsplitssh.tests/TC_00_Direct_fedora-44-xfce
started
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_000_agent_holds_key ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_010_cli_list ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_020_forwarded_list_matches_vault ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_030_forwarded_sign ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_040_private_key_stays_in_vault ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_050_cli_reload ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_060_cli_add_passthrough ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_070_cli_rejects_bad_agent ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options ... ok

----------------------------------------------------------------------
Ran 10 tests in 1512.312s

OK
(exit 0)
## tests done 2026-12-15T14:00:08Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>

<details>
<summary>Debian 13: shipped 1.1.0, then this PR, repository tests</summary>

```text
## tests: template debian-13-xfce, package in the template: stock qubes-split-ssh_1.1.0-1+deb13u1_all.deb 2026-12-15T12:45:55Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=debian-13-xfce python3 -m qubes.tests.run -vsplitssh.tests/TC_00_Direct_debian-13-xfce
started
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_000_agent_holds_key ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_010_cli_list ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_020_forwarded_list_matches_vault ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_030_forwarded_sign ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_040_private_key_stays_in_vault ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_050_cli_reload ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_060_cli_add_passthrough ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_070_cli_rejects_bad_agent ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 10 tests in 1371.404s

FAILED (failures=1)
(exit 1)
## tests done 2026-12-15T13:08:48Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template debian-13-xfce, package in the template: fix qubes-split-ssh_1.1.0-1+deb13u1+fix_all.deb 2026-12-15T14:00:08Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=debian-13-xfce python3 -m qubes.tests.run -vsplitssh.tests/TC_00_Direct_debian-13-xfce
started
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_000_agent_holds_key ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_010_cli_list ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_020_forwarded_list_matches_vault ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_030_forwarded_sign ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_040_private_key_stays_in_vault ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_050_cli_reload ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_060_cli_add_passthrough ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_070_cli_rejects_bad_agent ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options ... ok

----------------------------------------------------------------------
Ran 10 tests in 1461.513s

OK
(exit 0)
## tests done 2026-12-15T14:24:32Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>

<details>
<summary>Reverted: shipped 1.1.0 again, and the final commit's two tests on its build and on 1.1.0</summary>

```text
## tests: template fedora-44-xfce, package in the template: stock qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2026-12-15T14:37:29Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options ... FAIL
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 265, in test_080_agent_applies_add_options
    self.assertNotEqual(ret, 0, "the agent signed without confirmation")
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 0 == 0 : the agent signed without confirmation

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 2 tests in 353.517s

FAILED (failures=2)
(exit 1)
## tests done 2026-12-15T14:43:25Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template debian-13-xfce, package in the template: stock qubes-split-ssh_1.1.0-1+deb13u1_all.deb 2026-12-15T14:43:25Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=debian-13-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 2 tests in 253.308s

FAILED (failures=1)
(exit 1)
## tests done 2026-12-15T14:47:40Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template fedora-44-xfce, package in the template: final qubes-split-ssh-1.1.0-1.final.fc44.noarch.rpm 2026-12-15T15:00:50Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.final.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options ... ok

----------------------------------------------------------------------
Ran 2 tests in 302.206s

OK
(exit 0)
## tests done 2026-12-15T15:05:55Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template debian-13-xfce, package in the template: final qubes-split-ssh_1.1.0-1+deb13u1+final_all.deb 2026-12-15T15:05:55Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.final.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=debian-13-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options ... ok

----------------------------------------------------------------------
Ran 2 tests in 263.474s

OK
(exit 0)
## tests done 2026-12-15T15:10:20Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template fedora-44-xfce, package in the template: stock qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2026-12-15T15:12:43Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.final.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options ... FAIL
dom0: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_080_agent_applies_add_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 265, in test_080_agent_applies_add_options
    self.assertNotEqual(ret, 0, "the agent signed without confirmation")
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 0 == 0 : the agent signed without confirmation

======================================================================
FAIL: splitssh.tests/TC_00_Direct_fedora-44-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 2 tests in 326.535s

FAILED (failures=2)
(exit 1)
## tests done 2026-12-15T15:18:12Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca

## tests: template debian-13-xfce, package in the template: stock qubes-split-ssh_1.1.0-1+deb13u1_all.deb 2026-12-15T15:18:12Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
dom0 test package: qubes-split-ssh-dom0-1.1.0-1.final.fc41.noarch
$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=debian-13-xfce python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
started
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_080_agent_applies_add_options ... ok
dom0: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options ... FAIL

======================================================================
FAIL: splitssh.tests/TC_00_Direct_debian-13-xfce/test_090_cli_reload_fails_on_unreadable_options
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib/python3.13/site-packages/splitssh/tests.py", line 280, in test_090_cli_reload_fails_on_unreadable_options
    self.assertNotEqual(
    ~~~~~~~~~~~~~~~~~~~^
        p.returncode, 0, "reload ignored the file: {}".format(create)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
AssertionError: 0 == 0 : reload ignored the file: install -m 000 /dev/null

----------------------------------------------------------------------
Ran 2 tests in 281.361s

FAILED (failures=1)
(exit 1)
## tests done 2026-12-15T15:22:56Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>

<details>
<summary>Before: shipped 1.1.0, Fedora 44, a vault boot seen from the client, then the error cases</summary>

```text
## scenario: template fedora-44-xfce, build in the template: stock qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2026-12-15T14:47:49Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
$ cat /etc/qubes/policy.d/30-split-ssh-proof.policy
qubes.SshAgent +work client vault allow

### S1. vault: five keys and the boot hook of the split_ssh Ansible role
  total 56
  -rw-r--r--. 1 user user   3 Dec 15 14:48 confirm-options
  -rw-------. 1 user user 411 Dec 15 14:48 id_confirm
  -rw-r--r--. 1 user user  98 Dec 15 14:48 id_confirm.pub
  -rw-r--r--. 1 user user   3 Dec 15 14:48 id_confirm.ssh-add-option
  -rw-------. 1 user user 399 Dec 15 14:48 id_dest
  -rw-r--r--. 1 user user  93 Dec 15 14:48 id_dest.pub
  -rw-r--r--. 1 user user  14 Dec 15 14:48 id_dest.ssh-add-option
  -rw-------. 1 user user 399 Dec 15 14:48 id_life
  -rw-r--r--. 1 user user  94 Dec 15 14:48 id_life.pub
  -rw-r--r--. 1 user user   6 Dec 15 14:48 id_life.ssh-add-option
  -rw-------. 1 user user 411 Dec 15 14:48 id_link
  -rw-r--r--. 1 user user  96 Dec 15 14:48 id_link.pub
  lrwxrwxrwx. 1 user user  15 Dec 15 14:48 id_link.ssh-add-option -> confirm-options
  -rw-------. 1 user user 399 Dec 15 14:48 id_plain
  -rw-r--r--. 1 user user  92 Dec 15 14:48 id_plain.pub
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 60
id_dest.ssh-add-option: -h github.com
id_link.ssh-add-option: -c
#!/bin/sh
systemctl --no-block restart split-ssh-agent@work.service
active

### S2. the vault boots, the boot hook restarts split-ssh-agent@work.service, the service loads the keys
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, agent service active, active for 7 s, restarts 0, now 14:50:32
$ split-ssh list work
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 5
      1   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1   avc:  denied  { read } for  comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1   avc:  denied  { read } for  comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      2   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
service timeline (each ssh-add runs in its own runuser session):
Dec 15 14:50:24.676497 vault systemd[1]: Started split-ssh-agent@work.service - split-SSH agent for work.
Dec 15 14:50:26.853546 vault runuser[628]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:50:28.007663 vault runuser[639]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:50:28.659621 vault runuser[642]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:50:29.859450 vault runuser[648]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
client: forwarder active, now 14:50:37
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### S3. 130 s after the service started (the -t 60 key should be gone)
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, agent service active, active for 131 s, restarts 0, now 14:52:35
$ split-ssh list work
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 5
      1   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1   avc:  denied  { read } for  comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      1   avc:  denied  { read } for  comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      2   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
client: forwarder active, now 14:52:37
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E1. split-ssh reload work with an option file the vault user can't read (mode 000)
----------. 1 user user 3 Dec 15 14:48 id_confirm.ssh-add-option
$ split-ssh reload work
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-60s)
Lifetime set to 00:01:00
Identity added: /home/user/.ssh/identities.d/work/id_link (linked-options)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_plain (no-options)
(exit 0)
$ split-ssh list work
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
(exit 0)
client: forwarder active, now 14:52:41
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E1b. the option file readable again; split-ssh add work (no arguments) scans the directory
-rw-------. 1 user user 3 Dec 15 14:48 id_confirm.ssh-add-option
$ split-ssh add work
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-60s)
Lifetime set to 00:01:00
Identity added: /home/user/.ssh/identities.d/work/id_link (linked-options)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_plain (no-options)
(exit 0)
$ split-ssh list work
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
client: forwarder active, now 14:52:45
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E2. the service restarted while one option file is a dangling link
lrwxrwxrwx. 1 user user 12 Dec 15 14:52 id_confirm.ssh-add-option -> /nonexistent
     Active: active (running) since Tue 2026-12-15 14:52:53 UTC; 12s ago
restarts: 0
client: forwarder active, now 14:53:08
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E3. the option file fixed again; the next automatic restart loads the keys
-rw-r--r--. 1 user user 3 Dec 15 14:53 id_confirm.ssh-add-option
vault: qubes-split-ssh-1.1.0-1.fc44.noarch, agent service active, active for 20 s, restarts 0, now 14:53:13
$ split-ssh list work
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 11
      1   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      2   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
      2   avc:  denied  { read } for  comm="start-agent" name="id_dest.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      2   avc:  denied  { read } for  comm="start-agent" name="id_life.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
      4   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
client: forwarder active, now 14:53:14
$ ssh-add -l
256 SHA256:jz8vRMHH/qn8ZWBm3gmze8b45LVpxzvuz+I/GqIAHeM confirm-each-use (ED25519)
256 SHA256:kMUQS3KASluXdkgeddMZwSpX0tNYuAeb7sI3aIvLD9U only-github (ED25519)
256 SHA256:Sf7JZRBTisgyPuqz1PSgvrhgf47J1eZ9k/+m1FBYaOg lifetime-60s (ED25519)
256 SHA256:Riysc+7edsmMNcYbX5f1kQmd5FCvNXVbUr414eQFJCs linked-options (ED25519)
256 SHA256:1UsRLc3WEujuA44Xtmlv8ri89C206vAqr1eVbRvfNjA no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
## scenario done 2026-12-15T14:53:26Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>

<details>
<summary>After: this PR, Fedora 44, a vault boot seen from the client, then the error cases</summary>

```text
## scenario: template fedora-44-xfce, build in the template: fix qubes-split-ssh-1.1.0-1.fix.fc44.noarch.rpm 2026-12-15T14:24:32Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
$ cat /etc/qubes/policy.d/30-split-ssh-proof.policy
qubes.SshAgent +work client vault allow

### S1. vault: five keys and the boot hook of the split_ssh Ansible role
  total 56
  -rw-r--r--. 1 user user   3 Dec 15 14:25 confirm-options
  -rw-------. 1 user user 411 Dec 15 14:25 id_confirm
  -rw-r--r--. 1 user user  98 Dec 15 14:25 id_confirm.pub
  -rw-r--r--. 1 user user   3 Dec 15 14:25 id_confirm.ssh-add-option
  -rw-------. 1 user user 399 Dec 15 14:25 id_dest
  -rw-r--r--. 1 user user  93 Dec 15 14:25 id_dest.pub
  -rw-r--r--. 1 user user  14 Dec 15 14:25 id_dest.ssh-add-option
  -rw-------. 1 user user 399 Dec 15 14:25 id_life
  -rw-r--r--. 1 user user  94 Dec 15 14:25 id_life.pub
  -rw-r--r--. 1 user user   6 Dec 15 14:25 id_life.ssh-add-option
  -rw-------. 1 user user 411 Dec 15 14:25 id_link
  -rw-r--r--. 1 user user  96 Dec 15 14:25 id_link.pub
  lrwxrwxrwx. 1 user user  15 Dec 15 14:25 id_link.ssh-add-option -> confirm-options
  -rw-------. 1 user user 399 Dec 15 14:25 id_plain
  -rw-r--r--. 1 user user  92 Dec 15 14:25 id_plain.pub
id_confirm.ssh-add-option: -c
id_life.ssh-add-option: -t 60
id_dest.ssh-add-option: -h github.com
id_link.ssh-add-option: -c
#!/bin/sh
systemctl --no-block restart split-ssh-agent@work.service
active

### S2. the vault boots, the boot hook restarts split-ssh-agent@work.service, the service loads the keys
vault: qubes-split-ssh-1.1.0-1.fix.fc44.noarch, agent service active, active for 12 s, restarts 0, now 14:27:07
$ split-ssh list work
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 1
      1   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
service timeline (each ssh-add runs in its own runuser session):
Dec 15 14:26:55.906486 vault systemd[1]: Started split-ssh-agent@work.service - split-SSH agent for work.
Dec 15 14:26:59.785362 vault runuser[633]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:27:01.745567 vault runuser[643]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:27:03.923229 vault runuser[653]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:27:04.523260 vault runuser[673]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:27:04.839802 vault runuser[685]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
Dec 15 14:27:05.044525 vault runuser[693]: pam_unix(runuser:session): session opened for user user(uid=1000) by (uid=0)
client: forwarder active, now 14:27:12
$ ssh-add -l
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### S3. 130 s after the service started (the -t 60 key should be gone)
vault: qubes-split-ssh-1.1.0-1.fix.fc44.noarch, agent service active, active for 130 s, restarts 0, now 14:29:06
$ split-ssh list work
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 1
      1   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
client: forwarder active, now 14:29:08
$ ssh-add -l
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
key 'lifetime-60s': not offered by the agent
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E1. split-ssh reload work with an option file the vault user can't read (mode 000)
----------. 1 user user 3 Dec 15 14:25 id_confirm.ssh-add-option
$ split-ssh reload work
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied
(exit 1)
$ split-ssh list work
The agent has no identities.
(exit 1)
client: forwarder active, now 14:29:13
$ ssh-add -l
The agent has no identities.
key 'confirm-each-use': not offered by the agent
key 'lifetime-60s': not offered by the agent
key 'only-github': not offered by the agent
key 'linked-options': not offered by the agent
key 'no-options': not offered by the agent

### E1b. the option file readable again; split-ssh add work (no arguments) scans the directory
-rw-------. 1 user user 3 Dec 15 14:25 id_confirm.ssh-add-option
$ split-ssh add work
Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_dest (only-github)
Identity added: /home/user/.ssh/identities.d/work/id_life (lifetime-60s)
Lifetime set to 00:01:00
Identity added: /home/user/.ssh/identities.d/work/id_link (linked-options)
The user must confirm each use of the key
Identity added: /home/user/.ssh/identities.d/work/id_plain (no-options)
(exit 0)
$ split-ssh list work
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
client: forwarder active, now 14:29:15
$ ssh-add -l
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client

### E2. the service restarted while one option file is a dangling link
lrwxrwxrwx. 1 user user 12 Dec 15 14:29 id_confirm.ssh-add-option -> /nonexistent
     Active: activating (auto-restart) (Result: exit-code) since Tue 2026-12-15 14:29:30 UTC; 2s ago
restarts: 1
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: No such file or directory
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: No such file or directory
client: forwarder active, now 14:29:34
$ ssh-add -l
error fetching identities: communication with agent failed
key 'confirm-each-use': not offered by the agent
key 'lifetime-60s': not offered by the agent
key 'only-github': not offered by the agent
key 'linked-options': not offered by the agent
key 'no-options': not offered by the agent

### E3. the option file fixed again; the next automatic restart loads the keys
-rw-r--r--. 1 user user 3 Dec 15 14:29 id_confirm.ssh-add-option
vault: qubes-split-ssh-1.1.0-1.fix.fc44.noarch, agent service active, active for 1 s, restarts 3, now 14:29:44
$ split-ssh list work
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
SELinux Enforcing; start-agent AVC denials this boot: 2
      2   avc:  denied  { read } for  comm="start-agent" name="id_link.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=lnk_file permissive=0
client: forwarder active, now 14:29:45
$ ssh-add -l
256 SHA256:GZfGKUbaWCozVpbypnYCkdM7cRW+n2a2kZRGNvczBsU confirm-each-use (ED25519)
256 SHA256:Rdn5D+/hJgR3mIpkKhPQ/loI/3sODuJHh30PyU1aIcA only-github (ED25519)
256 SHA256:QJmim49Y630QcJ4SCH/xMGBKHNaaprqCiLxVR3NebtY lifetime-60s (ED25519)
256 SHA256:npiOBq1QPnIwo5EY5BNmhCLf62LPalWah+AB6LYyb3g linked-options (ED25519)
256 SHA256:sZDWggEYDSOlqi9yCLYjptEl9ugetnklhq/NqxBEzdU no-options (ED25519)
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'lifetime-60s'
Signing file m
Write signature to m.sig
  => SIGNED for the client
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'only-github'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'linked-options'
Signing file m
Couldn't sign message (signer): agent refused operation
Signing m failed: agent refused operation
  => refused
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'no-options'
Signing file m
Write signature to m.sig
  => SIGNED for the client
## scenario done 2026-12-15T14:29:56Z  dom0: Qubes release 4.3.2 (R4.3), qubes-core-dom0-4.3.53-1.fc41.noarch, Xen 4.19.6, dom0 KSM run=0, boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca
```

</details>
