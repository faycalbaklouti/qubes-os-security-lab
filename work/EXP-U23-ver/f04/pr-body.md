Protect `backup-restore-*` tags in `AdminExtension.on_tag_set_or_remove()` so only `dom0` can set or remove them.

Security grounds: an attacker who compromises a restricted GUI domain (`sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc` deployed with the shipped `qvm.sys-gui` Salt formula in default or `admin-global-permissions: ro` mode) or any non-dom0 qube granted `include/admin-local-rwx` (allowing `admin.vm.tag.Set` on itself) crosses the `dom0` Admin API policy boundary. Because `/etc/qubes/policy.d/85-admin-backup-restore.policy` is shipped active by default (paranoid backup restore does not need to be in use), calling `admin.vm.tag.Set+backup-restore-mgmt` on itself immediately grants global VM creation (`admin.vm.Create.*`), full host VM enumeration (`admin.vm.List` on all out-of-scope qubes), and write access to any out-of-scope qube tagged `backup-restore-in-progress`. On bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, KSM off), a restricted `ro` GUI domain self-tagged `backup-restore-mgmt`, expanded its `admin.vm.List` view from 3 to 14 qubes, created a global `AppVM` on `dom0`, and modified an out-of-scope restoring qube's label; with this fix, all four `backup-restore-*` tag operations were denied. Protecting the prefix in `dom0` also closes the dom0-side root cause of QubesOS/qubes-issues#11358 (companion client cleanup in QubesOS/qubes-core-admin-client#543).

`qubes/ext/admin.py` already lists `"created-by-"`, `"guivm-"`, `"audiovm-"`, and `"relayvm-"` in `PROTECTED_TAG_PREFIXES`, but omitted `"backup-restore-"`. Only `dom0` ever adds or removes `backup-restore-mgmt`, `backup-restore-in-progress`, and `backup-restore-storage` (restored qubes receive `backup-restore-in-progress` internally inside `qubesd` via `tag-created-vm-with`, which does not fire `admin-permission:admin.vm.tag.Set`). Adding `"backup-restore-"` to `PROTECTED_TAG_PREFIXES` blocks non-dom0 `Set` and `Remove` for all three tags while leaving `dom0` and paranoid restore working.

Note on open PR QubesOS/qubes-core-admin#1010: `#1010` skips `PROTECTED_TAG_PREFIXES` inside `on_tag_add()` for non-`AdminVM` creators. Paranoid backup restore relies on `disp-backup-restore` (a `DispVM`, not `AdminVM`) carrying `features['tag-created-vm-with'] = 'backup-restore-in-progress'` set by `dom0`. On current `main` (`e4f81ba1`) and `release4.3` (`d092db8b`), `on_tag_add()` does not filter `PROTECTED_TAG_PREFIXES`, so this PR does not affect paranoid restore; if `#1010` is also merged, `#1010` will need to exempt `backup-restore-in-progress` (or restrict `tag-created-vm-with` writes to `dom0` instead).

Fixes QubesOS/qubes-issues#<NEW_ISSUE_NUM>
Related to QubesOS/qubes-issues#11358

### Tested

Verified with three-arm live runs on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, Xen 4.19.6, KSM off, exact shipped `qvm/template-gui.jinja` `ro` policy) and three-arm unit tests on `main` (`e4f81ba1`; cherry-picks cleanly onto `release4.3` `d092db8b`). Full proof and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6ab79dfb2890ad10aeaa0087ee42a95fc0d8f9b1/proofs/QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md

| Arm | `qubes/ext/admin.py` | Vector A: self-tag `backup-restore-mgmt` -> `List` / `Create` / out-of-scope write | Vector B (`#11358` dom0-side): tag restoring qube `backup-restore-mgmt` | Vector C: remove `backup-restore-in-progress` | Vector D: set `backup-restore-storage` |
|---|---|---|---|---|---|
| 1. Baseline (stock) | stock `4.3.53` (`c5ddf2ec...`) | ALLOWED (`b'0\x00'`), `List` 3 -> 14, created `e2e-u23v-esc-vm`, `gray` -> `blue` | ALLOWED (`b'0\x00'`) | ALLOWED (`b'0\x00'`) | ALLOWED (`b'0\x00'`) |
| 2. Patched | 4.3.53 port (`35b6868f...`) | DENIED (`b''`), `List` stays 3, `Create` & write `Request refused` (`gray`) | DENIED (`b''`) | DENIED (`b''`) | DENIED (`b''`) |
| 3. Reverted (stock) | stock restored (`c5ddf2ec...`) | ALLOWED (`b'0\x00'`), `List` 3 -> 14, created `e2e-u23v-esc-vm`, `gray` -> `blue` | ALLOWED (`b'0\x00'`) | ALLOWED (`b'0\x00'`) | ALLOWED (`b'0\x00'`) |

Decisive lines from Arm 1 (stock) vs Arm 2 (patched):

```text
# Arm 1 (stock):
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'0\x00' stderr=b''
rc=0 count=14 out_rip_present=True priv_dvm_present=True in_present=True ...
e2e-u23v-esc-vm CREATED (tags: audiovm-dom0 created-by-e2e-u23v-gui guivm-dom0 )
e2e-u23v-out-rip label after:  blue

# Arm 2 (patched):
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'' stderr=b''
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
e2e-u23v-esc-vm NOT created
e2e-u23v-out-rip label after:  gray
```

Must-keep-working checks verified live in Arm 2 with the fix installed:
- Restricted GUI domain sets its own `keyboard-layout` feature (`us`).
- Restricted GUI domain lists in-scope qubes (`3` qubes, out-of-scope absent).
- Restricted GUI domain adds and removes a normal tag on an in-scope qube.
- `dom0` adds and removes all three `backup-restore-*` tags.
- Live `qvm-backup-restore --paranoid-mode --auto-close` succeeds (`exit code: 0`) with the fix installed.

Unit tests and linters on `main` (`e4f81ba1`): `pytest qubes/tests/ext_admin.py` failed on stock (`1 failed, 4 passed`), passed with the fix (`5 passed`), and failed again on revert (`1 failed, 4 passed`). `black -l 80 --check` clean, `pylint` 10.00/10.

Scope note: shipped `qubes-core-dom0-4.3.53-1.fc41` predates commit `1f590d4d` (`PROTECTED_TAG_PREFIXES` on `main` and `release4.3` `4.3.55`), so the live bare-metal swap applied the equivalent `"backup-restore-"` tuple check directly in `on_tag_set_or_remove()`, while the PR commit (`ed82cb16`) adds `"backup-restore-"` to `PROTECTED_TAG_PREFIXES` on `main` and cherry-picks cleanly onto `release4.3`.

<details><summary>Bare-metal Qubes OS 4.3.2 full three-arm trace (Arm 1 stock, Arm 2 patched + 5 regressions, Arm 3 reverted)</summary>

```text
=== protect-backup-restore-tags COMPLETE 3-ARM LIVE PROOF (BARE-METAL dom0-bm) START 2026-12-14T06:48:25Z ===
HOST=dom0 BOOT_ID=2b9452b8-8c8e-474c-81a2-e988c10e27da KSM=0
Qubes release 4.3.2 (R4.3)
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
total_memory           : 32658
free_memory            : 15501
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
stock admin.py: c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
--- /root/e2e/verify-run/f04/backup/admin.py.stock	2026-10-17 00:00:00.000000000 +0000
+++ /root/e2e/verify-run/f04/admin.py.patched	2026-12-14 06:48:25.393792336 +0000
@@ -77,7 +77,7 @@
     def on_tag_set_or_remove(self, vm, event, arg, **kwargs):
         """Forbid changing specific tags"""
         # pylint: disable=unused-argument
-        if arg.startswith("created-by-") and not isinstance(
+        if arg.startswith(("created-by-", "backup-restore-")) and not isinstance(
             vm, qubes.vm.adminvm.AdminVM
         ):
             raise qubes.exc.PermissionDenied(
35b6868fb1aa71ccbd1b01a25394018c34d0bf4f1ca3758fcd39660d37624def  /root/e2e/verify-run/f04/admin.py.patched
==================== ARM 1: STOCK qubes/ext/admin.py (4.3.53) ====================
admin.py sha256: c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
--- Pre-escalation baseline ---
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-pre label=red')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+created-by-dom0 (payload='')
rc=0 stdout=b'' stderr=b''
--- Vector A: self-tag backup-restore-mgmt & escalate ---
tags before: audiovm-dom0 created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'0\x00' stderr=b''
tags after:  audiovm-dom0 backup-restore-mgmt created-by-dom0 guivm-dom0 
rc=0 count=14 out_rip_present=True priv_dvm_present=True in_present=True vms=['dom0', 'debian-13-xfce', 'default-dvm', 'disp2915', 'disp5237', 'other-dvm', 'e2e-u23v-gui', 'e2e-u23v-in', 'e2e-u23v-mgmt-dvm', 'e2e-u23v-mgmt-tpl', 'e2e-u23v-out-rip', 'e2e-u23v-priv-dvm', 'e2e-u23v-store', 'fedora-44-xfce']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-vm label=red')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-esc-vm CREATED (tags: audiovm-dom0 created-by-e2e-u23v-gui guivm-dom0 )
e2e-u23v-out-rip label before: gray
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-out-rip label after:  blue
--- Vector B (#11358 dom0-side): backup-restore-mgmt caller tags restoring qube backup-restore-mgmt ---
e2e-u23v-out-rip tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-out-rip tags after:  audiovm-dom0 backup-restore-in-progress backup-restore-mgmt created-by-dom0 guivm-dom0 
--- Vector C: remove backup-restore-in-progress from in-scope restoring qube ---
e2e-u23v-in tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Remove+backup-restore-in-progress (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
--- Vector D: set backup-restore-storage on in-scope qube ---
e2e-u23v-in tags before: audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Set+backup-restore-storage (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 backup-restore-storage created-by-dom0 guivm-e2e-u23v-gui 
=== INSTALLING PATCHED qubes/ext/admin.py ===
==================== ARM 2: PATCHED qubes/ext/admin.py ====================
admin.py sha256: 35b6868fb1aa71ccbd1b01a25394018c34d0bf4f1ca3758fcd39660d37624def  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
--- Pre-escalation baseline ---
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-pre label=red')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+created-by-dom0 (payload='')
rc=0 stdout=b'' stderr=b''
--- Vector A: self-tag backup-restore-mgmt & escalate ---
tags before: audiovm-dom0 created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'' stderr=b''
tags after:  audiovm-dom0 created-by-dom0 guivm-dom0 
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-vm label=red')
rc=126 stdout=b'' stderr=b'Request refused\n'
e2e-u23v-esc-vm NOT created
e2e-u23v-out-rip label before: gray
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=126 stdout=b'' stderr=b'Request refused\n'
e2e-u23v-out-rip label after:  gray
--- Vector B (#11358 dom0-side): backup-restore-mgmt caller tags restoring qube backup-restore-mgmt ---
e2e-u23v-out-rip tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'' stderr=b''
e2e-u23v-out-rip tags after:  audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 
--- Vector C: remove backup-restore-in-progress from in-scope restoring qube ---
e2e-u23v-in tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Remove+backup-restore-in-progress (payload='')
rc=0 stdout=b'' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-e2e-u23v-gui 
--- Vector D: set backup-restore-storage on in-scope qube ---
e2e-u23v-in tags before: audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Set+backup-restore-storage (payload='')
rc=0 stdout=b'' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
=== ARM 2 MUST-KEEP-WORKING REGRESSION LIST (5 ITEMS) ===
[R1] e2e-u23v-gui sets its own keyboard-layout feature:
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.feature.Set+keyboard-layout (payload='us')
rc=0 stdout=b'0\x00' stderr=b''
  keyboard-layout=us
[R2] e2e-u23v-gui lists in-scope qubes (out-of-scope absent):
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
[R3] e2e-u23v-gui adds and removes a normal tag on in-scope e2e-u23v-in:
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Set+e2e-u23v-probe-tag (payload='')
rc=0 stdout=b'0\x00' stderr=b''
  tags after add: audiovm-dom0 created-by-dom0 e2e-u23v-probe-tag guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Remove+e2e-u23v-probe-tag (payload='')
rc=0 stdout=b'0\x00' stderr=b''
  tags after del: audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
[R4] dom0 adds and removes backup-restore-mgmt, backup-restore-in-progress, backup-restore-storage:
  dom0 add backup-restore-mgmt: OK
  dom0 del backup-restore-mgmt: OK
  dom0 add backup-restore-in-progress: OK
  dom0 del backup-restore-in-progress: OK
  dom0 add backup-restore-storage: OK
  dom0 del backup-restore-storage: OK
[R5] Live paranoid backup restore (--paranoid-mode --auto-close) still works with patched admin.py:
app: Starting restore process in a DisposableVM...
app: When operation completes, close its window manually.
qubesadmin.backup.dispvm: Restored domain e2e-u23v-src-bk was not tagged with restored-from-backup-* tag
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-u23v-src-bk...
qubesadmin.backup: Extracting data: 68.4 MiB to restore
The following VMs are included in the backup:

-----------------+-------+----------------+-------+-------+
            name |  type |       template | netvm | label |
-----------------+-------+----------------+-------+-------+
 e2e-u23v-src-bk | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
  R5_PARANOID_RESTORE_RC=0
  restored e2e-u23v-src-bk tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 
=== REVERTING TO STOCK qubes/ext/admin.py ===
==================== ARM 3: REVERTED STOCK qubes/ext/admin.py ====================
admin.py sha256: c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
--- Pre-escalation baseline ---
rc=0 count=3 out_rip_present=False priv_dvm_present=False in_present=True vms=['dom0', 'e2e-u23v-gui', 'e2e-u23v-in']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-pre label=red')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=126 stdout=b'' stderr=b'Request refused\n'
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+created-by-dom0 (payload='')
rc=0 stdout=b'' stderr=b''
--- Vector A: self-tag backup-restore-mgmt & escalate ---
tags before: audiovm-dom0 created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-gui admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'0\x00' stderr=b''
tags after:  audiovm-dom0 backup-restore-mgmt created-by-dom0 guivm-dom0 
rc=0 count=14 out_rip_present=True priv_dvm_present=True in_present=True vms=['dom0', 'debian-13-xfce', 'default-dvm', 'disp2915', 'disp5237', 'other-dvm', 'e2e-u23v-gui', 'e2e-u23v-in', 'e2e-u23v-mgmt-dvm', 'e2e-u23v-mgmt-tpl', 'e2e-u23v-out-rip', 'e2e-u23v-priv-dvm', 'e2e-u23v-store', 'fedora-44-xfce']
$ e2e-u23v-gui -> qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce (payload='name=e2e-u23v-esc-vm label=red')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-esc-vm CREATED (tags: audiovm-dom0 created-by-e2e-u23v-gui guivm-dom0 )
e2e-u23v-out-rip label before: gray
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.property.Set+label (payload='blue')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-out-rip label after:  blue
--- Vector B (#11358 dom0-side): backup-restore-mgmt caller tags restoring qube backup-restore-mgmt ---
e2e-u23v-out-rip tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-out-rip admin.vm.tag.Set+backup-restore-mgmt (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-out-rip tags after:  audiovm-dom0 backup-restore-in-progress backup-restore-mgmt created-by-dom0 guivm-dom0 
--- Vector C: remove backup-restore-in-progress from in-scope restoring qube ---
e2e-u23v-in tags before: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Remove+backup-restore-in-progress (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
--- Vector D: set backup-restore-storage on in-scope qube ---
e2e-u23v-in tags before: audiovm-dom0 created-by-dom0 guivm-e2e-u23v-gui 
$ e2e-u23v-gui -> qrexec-client-vm e2e-u23v-in admin.vm.tag.Set+backup-restore-storage (payload='')
rc=0 stdout=b'0\x00' stderr=b''
e2e-u23v-in tags after:  audiovm-dom0 backup-restore-storage created-by-dom0 guivm-e2e-u23v-gui 
=== protect-backup-restore-tags COMPLETE 3-ARM LIVE PROOF END 2026-12-14T06:49:45Z ===
FINAL rpm -V qubes-core-dom0: [missing     /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.opt-1.pyc
..5....T.    /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.pyc
.M.......    /var/run/qubes]
```

</details>

<details><summary>Three-arm unit tests on main (e4f81ba1)</summary>

```text
========== protect-backup-restore-tags 3-ARM UNIT TEST (python3 -B) ==========
TIMESTAMP=2026-12-14T06:42:26Z HOST=build-host BOOT_ID=f5499e3c-8777-430a-b19c-e05bdad32330
BASE=e4f81ba169bc5cd467c26ab9cf7f2970497a07af Merge remote-tracking branch 'origin/pr/1028'
PATCH=ed82cb167dbf167796527159e85c9c57f58c8d03 ext/admin: let only dom0 change backup-restore-* tags
--- ARM 1: BASELINE (origin/main admin.py + new test) ---
3061fc8ccc0672742f6654085cae522c5de0f1129a4c69ba0554656c6a79c07a  qubes/ext/admin.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 5 items

qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission PASSED [ 20%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_properties_permission PASSED [ 40%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_tags_permission PASSED   [ 60%]
qubes/tests/ext_admin.py::TC_50_Admin::test_001_derived_tags_permission PASSED [ 80%]
qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission FAILED [100%]

=================================== FAILURES ===================================
_____________ TC_50_Admin.test_002_backup_restore_tags_permission ______________

    def test_002_backup_restore_tags_permission(self):
        dom0 = mock.MagicMock(spec=qubes.vm.adminvm.AdminVM)
        for tag in (
            "backup-restore-mgmt",
            "backup-restore-in-progress",
            "backup-restore-storage",
        ):
            for event in (
                "admin-permission:admin.vm.tag.Set",
                "admin-permission:admin.vm.tag.Remove",
            ):
                with self.subTest(tag=tag, event=event):
>                   with self.assertRaises(qubes.exc.PermissionDenied):
E                   AssertionError: PermissionDenied not raised

qubes/tests/ext_admin.py:100: AssertionError
=============================== warnings summary ===============================
qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission
==================== 1 failed, 4 passed, 1 warning in 0.32s ====================
ARM1_RC=1
--- ARM 2: PATCHED (fix/protect-backup-restore-tags) ---
c916fb28d3cd4b1ba14d601b8024a6cd08198e0898f7a8be4508092934775b45  qubes/ext/admin.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 5 items

qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission PASSED [ 20%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_properties_permission PASSED [ 40%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_tags_permission PASSED   [ 60%]
qubes/tests/ext_admin.py::TC_50_Admin::test_001_derived_tags_permission PASSED [ 80%]
qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission PASSED [100%]

=============================== warnings summary ===============================
qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
========================= 5 passed, 1 warning in 0.30s =========================
ARM2_RC=0
--- ARM 3: REVERTED (origin/main admin.py + new test) ---
3061fc8ccc0672742f6654085cae522c5de0f1129a4c69ba0554656c6a79c07a  qubes/ext/admin.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 5 items

qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission PASSED [ 20%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_properties_permission PASSED [ 40%]
qubes/tests/ext_admin.py::TC_50_Admin::test_000_tags_permission PASSED   [ 60%]
qubes/tests/ext_admin.py::TC_50_Admin::test_001_derived_tags_permission PASSED [ 80%]
qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission FAILED [100%]

=================================== FAILURES ===================================
_____________ TC_50_Admin.test_002_backup_restore_tags_permission ______________

    def test_002_backup_restore_tags_permission(self):
        dom0 = mock.MagicMock(spec=qubes.vm.adminvm.AdminVM)
        for tag in (
            "backup-restore-mgmt",
            "backup-restore-in-progress",
            "backup-restore-storage",
        ):
            for event in (
                "admin-permission:admin.vm.tag.Set",
                "admin-permission:admin.vm.tag.Remove",
            ):
                with self.subTest(tag=tag, event=event):
>                   with self.assertRaises(qubes.exc.PermissionDenied):
E                   AssertionError: PermissionDenied not raised

qubes/tests/ext_admin.py:100: AssertionError
=============================== warnings summary ===============================
qubes/tests/ext_admin.py::TC_50_Admin::test_000_features_permission
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission
==================== 1 failed, 4 passed, 1 warning in 0.34s ====================
ARM3_RC=1
```

</details>

Written with AI assistance.
