# End-to-end proof: `ext/admin`: let only dom0 change `backup-restore-*` tags

Posted commit: `7b820853b6ca84bfd2667c3b28c3c27196770a41` on `QubesOS/qubes-core-admin` `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` (same tree, `6f84e8277ab17e7931bdc4fc24d4457ea6136e41`, as the tested commit `ed82cb16`; only the commit message gained `Fixes QubesOS/qubes-issues#11358`). It cherry-picks cleanly onto `release4.3` `d092db8bd99f77b08eefa6e63e39b3313c26db34`.

## Security grounds and priority

The `backup-restore-*` tags select the rights in `85-admin-backup-restore.policy` (create qubes, list all qubes, configure qubes tagged `backup-restore-in-progress`, call `qubes.RestoreById` on qubes tagged `backup-restore-storage`). That policy is installed and active on every system. Before this change, any non-dom0 qube that may call `admin.vm.tag.Set` on itself, or on a qube being restored, could add these tags.

- A limited GUI domain. The `qvm.sys-gui`, `qvm.sys-gui-gpu` and `qvm.sys-gui-vnc` formulas give the GUI domain `admin-local-rwx` on itself. The shipped pillars set `admin-global-permissions: rwx`, which already gives the GUI domain full control, so that default setup gains nothing (marmarek in QubesOS/qubes-issues#11323). With `admin-global-permissions` set to `ro` or removed, a compromised GUI domain can tag itself `backup-restore-mgmt`, then create qubes and list every qube. This run used the `ro` setup.
- Paranoid backup restore. The restore DisposableVM, which parses an untrusted backup, may set tags on the qubes it restores, so it can leave `backup-restore-mgmt` on a restored qube (QubesOS/qubes-issues#11358; QubesOS/qubes-core-admin-client#543 removes it again at the end of the restore).

Priority `[sec:low]`: both setups are uncommon, and beyond listing and creating qubes the extra rights only matter while a paranoid restore is running. An earlier version of this README said the default GUI-domain setup was affected and rated it `[sec:mid]`; that was wrong, because the shipped pillar is `rwx`.

## Environment and versions

- Live host: bare-metal Qubes OS 4.3.2 (R4.3), KSM off in dom0 (`DOM0_KSM=0`), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`
- Kernel / Xen: `Linux 6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6` (`xen-hypervisor-4.19.6-7.fc41.x86_64`)
- Shipped dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`
- Policy: the rules `qvm/template-gui.jinja` writes for the test GUI domain `e2e-u23v-gui` with `admin-global-permissions: ro`, plus the unmodified `85-admin-backup-restore.policy`
- File hashes. 4.3.53 predates `PROTECTED_TAG_PREFIXES` (commit `1f590d4d`), so the live runs added `"backup-restore-"` to the equivalent `startswith()` check in `on_tag_set_or_remove()`:
  - Stock `qubes/ext/admin.py` (4.3.53): `c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6`
  - Patched `qubes/ext/admin.py` (4.3.53 port): `35b6868fb1aa71ccbd1b01a25394018c34d0bf4f1ca3758fcd39660d37624def`

## Three-arm bare-metal result

Log: `bm-arms123-complete.log`. Before the self-tag in all three arms, `e2e-u23v-gui` sees only 3 qubes (`dom0`, itself, `e2e-u23v-in`), and both `admin.vm.Create.AppVM` and a `label` change on the out-of-scope `e2e-u23v-out-rip` are refused by policy (`rc=126 Request refused`). In the trace, `b'0\x00'` is qubesd's success reply and an empty reply (`stdout=b''`) is a refusal.

| Arm | `qubes/ext/admin.py` | GUI domain tags itself `backup-restore-mgmt` | then `admin.vm.List` | then creates a qube | then relabels `e2e-u23v-out-rip` (tagged `backup-restore-in-progress`) | tags a qube being restored `backup-restore-mgmt` | removes `backup-restore-in-progress` | adds `backup-restore-storage` |
|---|---|---|---|---|---|---|---|---|
| 1. stock | `c5ddf2ec` | allowed | 14 qubes | created | gray to blue | allowed | allowed | allowed |
| 2. patched | `35b6868f` | refused | 3 qubes | `Request refused` | stays gray | refused | refused | refused |
| 3. reverted | `c5ddf2ec` | allowed | 14 qubes | created | gray to blue | allowed | allowed | allowed |

## Kept working with the change (Arm 2)

1. `e2e-u23v-gui` sets its own `keyboard-layout` feature.
2. `e2e-u23v-gui` lists its own qubes (3; the out-of-scope ones stay hidden).
3. `e2e-u23v-gui` adds and removes an ordinary tag on `e2e-u23v-in`.
4. dom0 adds and removes all three `backup-restore-*` tags.
5. `qvm-backup-restore --paranoid-mode --auto-close` from dom0 exits 0 and the restored qube gets its tags as usual.

## Unit tests and linters (`main` `e4f81ba1`)

`python3 -B -m pytest -v qubes/tests/ext_admin.py` (log `unit-3arm.log`): without the change `test_002_backup_restore_tags_permission` fails (1 failed, 4 passed), with it 5 passed, after the revert 1 failed and 4 passed. `black -l 80 --check` and `pylint` (10.00/10) are clean.

## Trade-off and interactions

- `qvm-backup-restore --paranoid-mode` adds and removes these tags itself through the Admin API. It keeps working from dom0 (item 5 above) but would now be refused if started from a management qube other than dom0.
- Restored qubes get `backup-restore-in-progress` inside qubesd from the restore DisposableVM's `tag-created-vm-with` feature (set by dom0), which `admin.vm.tag.Set` checks don't see. The open QubesOS/qubes-core-admin#1010 (same author) skips protected prefixes there when the creator is not dom0; merged together with this change it would break paranoid restore, so #1010 needs a rework first. #1010 and this change also both append a test to `qubes/tests/ext_admin.py` (textual conflict). QubesOS/qubes-core-admin#1025 also edits `qubes/ext/admin.py` and merges cleanly (`git merge-tree`).

## Files

- `bm-arms123-complete.log`: live bare-metal arms 1, 2 (with the 5 checks above) and 3
- `unit-3arm.log`: three-arm unit test output on `main` `e4f81ba1`
- `0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch`: the posted commit
