When `qubesctl` targets a qube, `ManageVM.salt_call()` reuses any pre-existing domain named `disp-mgmt-<target>` (truncated to 31 characters) without checking its class, template, or network isolation. If an untrusted backup restored with `qvm-backup-restore --paranoid-mode` plants a hidden `AppVM` with that name and a custom `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM` handler, a later `qubesctl` run grants it `qubes.VMRootShell` (`user=root`) into `<target>` and copies `<target>`'s rendered Salt pillars to it.

Always allocate a fresh `DispVM` with a random 8-hex suffix inside the 31-character limit instead of looking up `self.app.domains[name]`. Retry on `QubesException` only after clearing the domains cache and confirming the candidate name already exists in `self.app.domains`, while letting `QubesDaemonCommunicationError` and non-collision errors (such as a misconfigured management template) propagate on the first attempt. Move the `DispVM` property writes (`internal`, `gui`, `netvm`, `auto_cleanup`) inside the `try:` block and delete unstarted disposables in `finally:` on `QubesVMNotStartedError` so pre-start failures never leak a VM.

Tested on Qubes OS 4.3.2 (nested lab, KSM on at L0) comparing stock `qubes-mgmt-salt-admin-tools-4.2.4-1.fc41` against an RPM rebuilt from `release4.3` (`1dbe07847051`) with this change:

| Scenario | Stock (`4.2.4-1`) | Patched |
|---|---|---|
| `--paranoid-mode` restore of hidden `AppVM` `disp-mgmt-e2e-u17-victim`, then `qubesctl --targets=e2e-u17-victim test.ping` | Reused restored `AppVM`, wrote `/tmp/u17_01_root_proof` as `uid=0(root)`, captured `combined.sls` | Created fresh `DispVM` `disp-mgmt-e2e-u17-vict-96a9a6e0`, returned `True`, `0` events on restored `AppVM`, `CONFIRMED_NO_HIJACK` |
| Parallel `qubesctl` on two targets sharing a 21-char prefix | Both truncate to the same 31-char name | Both returned `True` (`PARALLEL_RC=0`) with distinct auto-cleaned disposables, `0` leftovers |
| Misconfigured management template (`fedora-44-xfce`) | Raised `QubesValueError` immediately | Raised `QubesValueError` on attempt `1` (no retry masking) |
| Live name collision & pre-start failure inside `try:` | Fixed lookup / leaked unstarted VM | Retried cleanly (`RC=0`); pre-start failure deleted unstarted `DispVM` from `qubesd` |

Unit tests pass (`8/8`, covering rogue `AppVM` bypass, shared 21-char prefixes, R4.3 `QubesValueError` and R4.4 `QubesException` name collisions, misconfigured template, `QubesDaemonNoResponseError`, pre-start feature failure, and `dispvm.start()` failure). `pylint` reports zero warnings on changed lines.

Untested scope: not tested on bare-metal hardware or on a live R4.4 `dom0` host (the R4.4 `QubesVMAlreadyExistsError` -> `QubesException` collision retry path is covered by unit test 4). On `release4.3`, `qubessalt/__init__.py` differs from `main` only in the `finally:` block's 4-space indentation around `main`'s `/run/qubes/policy.d/` signal-blocking change (`d8a2787`), which is orthogonal to `DispVM` allocation and cleanup.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/421e24923fd42a511140716eb4c1ef1099fa18d6/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

<details>
<summary>Before: stock qubes-mgmt-salt-admin-tools-4.2.4-1.fc41 (paranoid backup restore + qubesctl)</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:21:01Z
# uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 ksm_L0=on
# packages:
qubes-mgmt-salt-4.2.4-1.fc41.noarch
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
qubesadmin.backup: Extracting data: 90.5 MiB to restore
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
please wait... .......
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
internal feature: 1
tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-13 
=== Step 3: Start victim e2e-u17-victim and verify clean pre-state ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CLEAN_NO_PROOF_FILE
=== Step 4: Run stock qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping ===
e2e-u17-victim:
  e2e-u17-victim
      hi-from-restored-appvm
QUBESCTL_RC=0
=== Step 5: Verify root execution inside e2e-u17-victim ===
-rw-r--r--. 1 root root 141 Dec 13 02:23 /tmp/u17_01_root_proof
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
HIJACKED_BY=e2e-u17-victim VIA_SALT_RPC
=== Step 6: Verify restored AppVM persists and captured victim Salt pillar ===
please wait... .......
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
-rw-r--r--. 1 user user 135 Dec 13 02:23 /home/user/QubesIncoming/dom0/srv/pillar/combined.sls
```

</details>

<details>
<summary>After: patched qubes-mgmt-salt-admin-tools RPM (restored AppVM bypassed, fresh DispVM used)</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:24:40Z
# uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 ksm_L0=on
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-1.fc########################################
# installed:
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17rev.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
# sha256 qubessalt/__init__.py: f33f8135313a0f30cf7a3687cebfaed99e0fde0e1f9b832367ae1538aae2ac88  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
=== Step 1: Verify restored hidden AppVM disp-mgmt-e2e-u17-victim is STILL present and Halted ===
please wait... .......
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
internal=1 start_time_before=
=== Step 2: Clean victim proof file and confirm clean pre-state ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CLEAN_NO_PROOF_FILE
=== Step 3: Run patched qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping ===
e2e-u17-victim:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-rzu1naxw'}
    warnings.warn(
QUBESCTL_AFTER_RC=0
=== Step 4: Verify e2e-u17-victim has NO hijack proof file and disp-mgmt-e2e-u17-victim was NEVER started ===
ls: cannot access '/tmp/u17_01_root_proof': No such file or directory
CONFIRMED_NO_HIJACK
please wait... .......
NAME                      STATE   CLASS  TEMPLATE        NETVM
disp-mgmt-e2e-u17-victim  Halted  AppVM  fedora-44-xfce  -
start_time_after=
qubesd events for disp-mgmt-e2e-u17-victim since TS_MARK: 0
=== Step 5: Verify fresh unique disp-mgmt-* created and auto-cleaned in qubesd journal ===
Dec 13 02:24:42 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-vict-96a9a6e0: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17-vict-96a9a6e0
Dec 13 02:24:42 dom0 qubesd[2278]: INFO: Updating appmenus for 'disp-mgmt-e2e-u17-vict-96a9a6e0' in 'dom0'
Dec 13 02:24:42 dom0 qubesd[2278]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-vict-96a9a6e0' in 'dom0'
Dec 13 02:24:42 dom0 qubesd[2278]: INFO: Updating appmenus for 'disp-mgmt-e2e-u17-vict-96a9a6e0' in 'dom0'
Dec 13 02:24:43 dom0 qubesd[2278]: INFO: Removing appmenus for 'disp-mgmt-e2e-u17-vict-96a9a6e0' in 'dom0'
Dec 13 02:24:43 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-vict-96a9a6e0: Starting qube disp-mgmt-e2e-u17-vict-96a9a6e0
Dec 13 02:24:45 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-vict-96a9a6e0: Setting Qubes DB info for the qube
Dec 13 02:24:45 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-vict-96a9a6e0: Starting Qubes DB
Dec 13 02:24:45 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-vict-96a9a6e0: Activating qube
Dec 13 02:25:13 dom0 qubesd[2278]: WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-e2e-u17-vict-96a9a6e0') with payload of 0 bytes
Remaining disp-mgmt-* domains:
disp-mgmt-e2e-u17-victim
```

</details>

<details>
<summary>Regressions (live Qubes OS 4.3.2): parallel shared prefix, misconfigured template, collision retry, pre-start cleanup</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:26:07Z
qubes-mgmt-salt-admin-tools-4.2.4-2.u17rev.fc41.noarch
=== Regression 1a: Parallel qubesctl on two VMs sharing a 21-char prefix ===
e2e-u17-sharedprefix-vm1:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-r4w9yotm'}
    warnings.warn(
e2e-u17-sharedprefix-vm2:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-sq1alv4d'}
    warnings.warn(
PARALLEL_RC=0
Dec 13 02:28:05 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-shar-4b501289: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17-shar-4b501289
Dec 13 02:28:05 dom0 qubesd[2278]: INFO: vm.disp-mgmt-e2e-u17-shar-7faf1d7a: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17-shar-7faf1d7a
Leftover disp-mgmt-e2e-u17-shar-* domains: 0
=== Regression 1b: Misconfigured management template propagates real QubesValueError on attempt 1 ===
ATTEMPTS=1 EXC=QubesValueError: template for disposable (fedora-44-xfce) needs to be an AppVM with template_for_dispvms=True
CONFIRMED_MISCONFIGURED_TEMPLATE_IMMEDIATE_RAISE
=== Regression 1c: Live R4.3.2 name collision retries cleanly and succeeds ===
COLLISION_ATTEMPTS=['disp-mgmt-e2e-u17-vict-deadbeef', 'disp-mgmt-e2e-u17-vict-feedface'] RC=0 OUT_FIRST=['    True', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.']
CONFIRMED_LIVE_COLLISION_RETRY_AND_CLEANUP
=== Regression 1d: Live pre-start failure inside try: cleans up unstarted DispVM ===
CAUGHT=simulated failure setting feature gui CREATED=['disp-mgmt-e2e-u17-vict-a366c65d']
CONFIRMED_PRE_START_CLEANUP_NO_LEAK: disp-mgmt-e2e-u17-vict-a366c65d removed from qubesd
```

</details>

<details>
<summary>Unit tests (8/8 pass, including R4.3 and R4.4 collision exceptions)</summary>

```text
PASS 1 (rogue AppVM bypassed): disp-mgmt-vault-3d04359f
PASS 2 (shared 21-char prefix distinct): disp-mgmt-whonix-works-416dbd60 vs disp-mgmt-whonix-works-d3ba005a
PASS 3 (R4.3.2 QubesValueError collision retried): ['disp-mgmt-vault-aaaaaaaa', 'disp-mgmt-vault-bbbbbbbb']
PASS 4 (R4.4 QubesException collision retried): ['disp-mgmt-vault-11111111', 'disp-mgmt-vault-22222222']
PASS 5 (misconfigured template QubesValueError propagated without retry)
PASS 6 (QubesDaemonNoResponseError propagated without retry)
PASS 7 (pre-start feature failure cleaned up unstarted DispVM disp-mgmt-vault-1ae820de)
PASS 8 (dispvm.start() failure cleaned up unstarted DispVM disp-mgmt-vault-fde6fbcf)
F01_UNIT_ALL_8_PASS
```

</details>

Written with AI assistance.
