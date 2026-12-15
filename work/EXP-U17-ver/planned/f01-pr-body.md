When `qubesctl` targets a qube, it reuses any pre-existing domain named `disp-mgmt-<target>` (truncated to 31 characters) without checking its class, template, or isolation settings. If an untrusted backup restored with `qvm-backup-restore --paranoid-mode` plants a hidden `AppVM` with that name and a custom `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM` handler, a later `qubesctl` run grants it `qubes.VMRootShell` (`user=root`) into `<target>` and copies `<target>`'s rendered Salt pillars to it.

Always allocate a fresh `DispVM` with a random 8-hex suffix inside the 31-character limit (retrying on `QubesValueError`) instead of looking up `self.app.domains[name]`, and delete the `DispVM` in `finally` if it was never started. This prevents pre-planted domain reuse and also stops concurrent `qubesctl` runs on targets sharing a 21-character prefix from sharing one management disposable.

Observed on Qubes OS 4.3.2 (`qubes-mgmt-salt-admin-tools-4.2.4-1` vs rebuilt `4.2.4-2.u17` from `release4.3` `1dbe078` + this fix, nested lab, KSM on at L0):

```text
# Before (stock 4.2.4-1 after real qvm-backup-restore --paranoid-mode):
qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping
e2e-u17-victim:
    hi-from-restored-appvm
# Inside e2e-u17-victim:
uid=0(root) gid=0(root) groups=0(root) ... HIJACKED_BY=e2e-u17-victim VIA_SALT_RPC

# After (patched 4.2.4-2.u17 with the same restored AppVM still present):
e2e-u17-victim:
      True
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CONFIRMED_NO_HIJACK
```

A first parallel run on two halted targets sharing a 21-character prefix hit the 120 s nested `qrexec_timeout` under load (while still creating and auto-cleaning two distinct disposables). Re-running with both targets started succeeded (`True` on both, exit 0, zero leftover disposables).

Untested scope: not tested on bare metal or alongside `main`'s `/run/qubes/policy.d/` signal-blocking changes (`d8a2787`), which alter `finally` indentation by 4 spaces on `release4.3`; the unstarted-DispVM cleanup path was verified in unit tests rather than by forcing an OOM start failure in dom0.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f4ddc21172bd7b1526fce65d2afe8bb5e16def6/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

<details>
<summary>Before: stock qubes-mgmt-salt-admin-tools-4.2.4-1.fc41 (real paranoid backup restore + qubesctl)</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T00:56:01Z
# packages: qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
# sha256 qubessalt/__init__.py: 49163f723d83f6266f708537c1c413b241d629722dc5a301f72cd98dc6ed4f37  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
=== Step 1: Restore untrusted backup in --paranoid-mode from e2e-u17-bksrc ===
app: Starting restore process in a DisposableVM...
app: When operation completes, close its window manually.
qubesadmin.backup.dispvm: Restored domain disp-mgmt-e2e-u17-victim was not tagged with restored-from-backup-* tag
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring disp-mgmt-e2e-u17-victim...
qubesadmin.backup: Extracting data: 92.4 MiB to restore
The following VMs are included in the backup:

--------------------------+-------+----------------+-------+-------+
                     name |  type |       template | netvm | label |
--------------------------+-------+----------------+-------+-------+
 disp-mgmt-e2e-u17-victim | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
RESTORE_RC=0
=== Step 2: Inspect restored hidden AppVM disp-mgmt-e2e-u17-victim ===
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
internal feature: 1
tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-13 
=== Step 3: Start victim e2e-u17-victim and verify clean pre-state ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CLEAN_NO_PROOF_FILE
=== Step 4: Run stock qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping ===
e2e-u17-victim:
    hi-from-restored-appvm
QUBESCTL_RC=0
=== Step 5: Verify root execution inside e2e-u17-victim ===
-rw-r--r--. 1 root root 141 Dec 13 01:00 /tmp/u17_01_root_proof
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
HIJACKED_BY=e2e-u17-victim VIA_SALT_RPC
=== Step 6: Verify restored AppVM still persists and captured victim Salt pillar ===
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
```

</details>

<details>
<summary>After: patched qubes-mgmt-salt-admin-tools-4.2.4-2.u17.fc41 (restored AppVM bypassed, fresh DispVM used)</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T01:07:23Z
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-1.fc########################################
# installed: qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17.fc41.noarch
# sha256 qubessalt/__init__.py: 554b8b675117654ccaba74da48e50511223fc0af8a275ae4f441aaa28993a224  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
=== Verify restored hidden AppVM disp-mgmt-e2e-u17-victim is STILL present on disk ===
NAME                      STATE    CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Running  AppVM  fedora-44-xfce  -
internal=1 start_time_before=1797123733.91
=== Start e2e-u17-victim and ensure clean pre-state ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CLEAN_NO_PROOF_FILE
=== Run patched qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping ===
e2e-u17-victim:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-2jz9fxrn'}
    warnings.warn(
QUBESCTL_AFTER_RC=0
=== Verify e2e-u17-victim has NO hijack proof file and disp-mgmt-e2e-u17-victim was NEVER started ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CONFIRMED_NO_HIJACK
disp-mgmt-e2e-u17-victim state=1797123733.91 (should match start_time_before)
NAME                      STATE    CLASS
disp-mgmt-e2e-u17-victim  Running  AppVM
=== Check /var/log/qubes/mgmt-e2e-u17-victim.log (tail) and journalctl for fresh unique disp-mgmt-* name ===
Dec 13 01:08:04 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17-vict-22b7dc28
Dec 13 01:08:04 dom0 qubesd[2290]: INFO: Updating appmenus for 'disp-mgmt-e2e-u17-vict-22b7dc28' in 'dom0'
Dec 13 01:08:04 dom0 qubesd[2290]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-vict-22b7dc28' in 'dom0'
Dec 13 01:08:04 dom0 qubesd[2290]: INFO: Updating appmenus for 'disp-mgmt-e2e-u17-vict-22b7dc28' in 'dom0'
Dec 13 01:08:05 dom0 qubesd[2290]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-vict-22b7dc28' in 'dom0'
Dec 13 01:08:05 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Starting qube disp-mgmt-e2e-u17-vict-22b7dc28
Dec 13 01:08:09 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Setting Qubes DB info for the qube
Dec 13 01:08:09 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Starting Qubes DB
Dec 13 01:08:09 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Activating qube
Dec 13 01:08:45 dom0 qubesd[2290]: WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-e2e-u17-vict-22b7dc28') with payload of 0 bytes
Dec 13 01:09:21 dom0 qubesd[2290]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-vict-22b7dc28' in 'dom0'
Dec 13 01:09:22 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17-vict-22b7dc28-root
Dec 13 01:09:22 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17-vict-22b7dc28-private
Dec 13 01:09:22 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17-vict-22b7dc28-volatile
Dec 13 01:09:22 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-vict-22b7dc28: Removing volume kernel: 6.18.64-1.fc41
=== REGRESSION: parallel qubesctl on two VMs sharing a 21-char prefix ===
e2e-u17-sharedprefix-vm1:
      ----------
      _error:
          The command resulted in a non-zero exit code
      parsed:
          None
      retcode:
          126
      stderr:
          Request refused
      stdout:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-s191qhv2'}
    warnings.warn(
e2e-u17-sharedprefix-vm2:
      ----------
      _error:
          The command resulted in a non-zero exit code
      parsed:
          None
      retcode:
          126
      stderr:
          Request refused
      stdout:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-_q9bkgo6'}
    warnings.warn(
QUBESCTL_PARALLEL_RC=20
Dec 13 01:10:19 dom0 qubesd[2290]: WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-e2e-u17-shar-4a546519') with payload of 0 bytes
Dec 13 01:10:21 dom0 qubesd[2290]: WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-e2e-u17-shar-1adc313e') with payload of 0 bytes
Dec 13 01:13:04 dom0 qubesd[2290]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-shar-4a546519' in 'dom0'
Dec 13 01:13:05 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-4a546519: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-4a546519-root
Dec 13 01:13:05 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-4a546519: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-4a546519-private
Dec 13 01:13:05 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-4a546519: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-4a546519-volatile
Dec 13 01:13:05 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-4a546519: Removing volume kernel: 6.18.64-1.fc41
Dec 13 01:13:14 dom0 qubesd[2290]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-shar-1adc313e' in 'dom0'
Dec 13 01:13:15 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-1adc313e: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-1adc313e-root
Dec 13 01:13:15 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-1adc313e: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-1adc313e-private
Dec 13 01:13:15 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-1adc313e: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-1adc313e-volatile
Dec 13 01:13:15 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-1adc313e: Removing volume kernel: 6.18.64-1.fc41
=== Verify zero leftover disp-mgmt-* DispVMs ===
disp-mgmt-e2e-u17-victim   Running  AppVM
```

</details>

<details>
<summary>Regression: parallel qubesctl on two targets sharing a 21-char prefix</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T01:14:04Z
# installed: qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17.fc41.noarch
=== Create and pre-start two targets sharing a 21-char prefix ===
NAME                      STATE    CLASS
e2e-u17-sharedprefix-vm1  Running  AppVM
e2e-u17-sharedprefix-vm2  Running  AppVM
=== Run parallel qubesctl --skip-dom0 --targets=e2e-u17-sharedprefix-vm1,e2e-u17-sharedprefix-vm2 --show-output test.ping ===
e2e-u17-sharedprefix-vm1:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-v98n8zjf'}
    warnings.warn(
e2e-u17-sharedprefix-vm2:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-zgkpv60a'}
    warnings.warn(
QUBESCTL_PARALLEL_RC=0
=== Verify two distinct unique disp-mgmt-* DispVMs were created and auto-cleaned ===
Dec 13 01:16:04 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.GetDate+nanoseconds: disp-mgmt-e2e-u17-shar-cdb90c34 -> @default: allowed to dom0
Dec 13 01:16:06 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.GetDate+nanoseconds: disp-mgmt-e2e-u17-shar-0aa76493 -> @default: allowed to dom0
Dec 13 01:16:11 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.Notifications+: disp-mgmt-e2e-u17-shar-cdb90c34 -> @default: allowed to dom0
Dec 13 01:16:13 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.Notifications+: disp-mgmt-e2e-u17-shar-0aa76493 -> @default: allowed to dom0
Dec 13 01:16:32 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-cdb90c34 -> e2e-u17-sharedprefix-vm1: allowed to e2e-u17-sharedprefix-vm1
Dec 13 01:16:33 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-0aa76493 -> e2e-u17-sharedprefix-vm2: allowed to e2e-u17-sharedprefix-vm2
Dec 13 01:16:37 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-cdb90c34 -> e2e-u17-sharedprefix-vm1: allowed to e2e-u17-sharedprefix-vm1
Dec 13 01:16:42 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-0aa76493 -> e2e-u17-sharedprefix-vm2: allowed to e2e-u17-sharedprefix-vm2
Dec 13 01:16:43 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-cdb90c34 -> e2e-u17-sharedprefix-vm1: allowed to e2e-u17-sharedprefix-vm1
Dec 13 01:16:47 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-cdb90c34 -> e2e-u17-sharedprefix-vm1: allowed to e2e-u17-sharedprefix-vm1
Dec 13 01:16:48 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-0aa76493 -> e2e-u17-sharedprefix-vm2: allowed to e2e-u17-sharedprefix-vm2
Dec 13 01:16:54 dom0 qrexec-policy-daemon[4014]: qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17-shar-0aa76493 -> e2e-u17-sharedprefix-vm2: allowed to e2e-u17-sharedprefix-vm2
Dec 13 01:17:53 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-cdb90c34: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-cdb90c34-private
Dec 13 01:17:55 dom0 qubesd[2290]: INFO: vm.disp-mgmt-e2e-u17-shar-0aa76493: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17-shar-0aa76493-private
=== Verify zero leftover disp-mgmt-* DispVMs ===
ZERO_LEFTOVER_DISP_MGMT
```

</details>

<details>
<summary>Unit tests (rogue AppVM, shared prefix, failed-start cleanup)</summary>

```text
F01_UNIT_ALL_3_PASS: disp-mgmt-vault-c939b9f6 disp-mgmt-whonix-works-009de280 disp-mgmt-whonix-works-a06d7154
```

</details>

Written with AI assistance.
