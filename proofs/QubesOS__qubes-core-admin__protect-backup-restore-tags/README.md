# QubesOS/qubes-core-admin#1032: only dom0 can change backup-restore-* tags (bare-metal test of the first commit)

Before this change, a qube that may set tags on itself, or on a qube being restored, could give a qube the tags that grant the rights of the backup restore policy. With the change, only dom0 can set or remove them. In a bare-metal test with a limited GUI domain, the stock file let that domain tag itself `backup-restore-mgmt`, then list every qube and create a new one. The patched file refused it, and the reverted file allowed it again. The log is [bm-arms123-complete.log](bm-arms123-complete.log).

The pull request is QubesOS/qubes-core-admin#1032, still open on 18 Dec 2026, for QubesOS/qubes-issues#11358. Its description now links [a newer record](../QubesOS__qubes-core-admin__1032-r3/README.md) instead of this page. This page tested the commit as it was first posted.

## Security grounds and priority

The `backup-restore-*` tags select the rights that `85-admin-backup-restore.policy` grants:

- create qubes
- list all qubes
- configure the qubes tagged `backup-restore-in-progress`
- call `qubes.RestoreById` on the qubes tagged `backup-restore-storage`

That policy is installed and active on every system. Before this change, any non-dom0 qube that may call `admin.vm.tag.Set` on itself, or on a qube being restored, could add these tags. Two setups allow that:

- A limited GUI domain. The Salt formulas of sys-gui, sys-gui-gpu and sys-gui-vnc (`qvm.sys-gui*`) give the GUI domain `admin-local-rwx` on itself. The shipped pillars set `admin-global-permissions: rwx`, which already gives the GUI domain full control, so that default setup gains nothing (marmarek in QubesOS/qubes-issues#11323). If `admin-global-permissions` is set to `ro` or removed, a compromised GUI domain can tag itself. With the tag `backup-restore-mgmt` it can then create qubes and list every qube. This run used the `ro` setup.
- Paranoid backup restore. The restore DisposableVM parses an untrusted backup, and it may set tags on the qubes it restores. So it can leave `backup-restore-mgmt` on a restored qube (QubesOS/qubes-issues#11358). QubesOS/qubes-core-admin-client#543 removes the tag again at the end of the restore.

The priority is `[sec:low]`. Both setups are uncommon, and beyond listing and creating qubes, the extra rights matter only while a paranoid restore is running. An earlier version of this page said the default setup of the GUI domain was affected and rated it `[sec:mid]`. That was wrong, because the shipped pillar is `rwx`.

## Result on bare metal

Before the self-tag, in all three runs, the GUI domain saw only 3 qubes: dom0, itself and the one qube it may manage. The policy refused both `admin.vm.Create.AppVM` and a label change on an out-of-scope qube with `rc=126 Request refused`. In the trace, `b'0\x00'` is the success reply of qubesd, and an empty reply (`stdout=b''`) is a refusal.

Runs 1 and 3 (stock and reverted) had identical results and share a column. Tag suffixes:

- mgmt: `backup-restore-mgmt`
- in-progress: `backup-restore-in-progress`
- storage: `backup-restore-storage`

| Step by the GUI domain | Runs 1 and 3, stock | Run 2, patched |
|---|---|---|
| It tags itself with the mgmt tag | allowed | refused |
| then lists the qubes (`admin.vm.List`) | 14 qubes | 3 qubes |
| then creates a qube | created | `Request refused` |
| then relabels the out-of-scope qube, which has the in-progress tag | gray to blue | stays gray |
| It gives the mgmt tag to a qube being restored | allowed | refused |
| It removes the in-progress tag | allowed | refused |
| It adds the storage tag | allowed | refused |

Runs 1 and 3 ran the stock `qubes/ext/admin.py`, whose hash starts with `c5ddf2ec`. Run 2 ran the patched one, `35b6868f`. In the logs the names of the test qubes begin with `e2e-u23v-`: gui is the GUI domain, in the qube it may manage, and out-rip the out-of-scope qube.

These still worked in run 2:

1. The GUI domain sets its own `keyboard-layout` feature.
2. The GUI domain lists only its 3 qubes.
3. The GUI domain adds and removes an ordinary tag on the qube it may manage.
4. dom0 adds and removes all three `backup-restore-*` tags.
5. `qvm-backup-restore --paranoid-mode --auto-close` from dom0 exits 0, and the restored qube gets its tags as usual.

## What was tested

- Posted commit: `7b820853b6ca84bfd2667c3b28c3c27196770a41` on `QubesOS/qubes-core-admin`
- Base: `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`
- Tree: `6f84e8277ab17e7931bdc4fc24d4457ea6136e41`, the same as the tested commit `ed82cb16`

Only the commit message gained `Fixes QubesOS/qubes-issues#11358`. The commit cherry-picks cleanly onto `release4.3` `d092db8bd99f77b08eefa6e63e39b3313c26db34`.

- Machine: bare-metal Qubes OS 4.3.2 (R4.3), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- KSM: off in dom0 (`DOM0_KSM=0`). Nothing in this test depends on timing or memory.
- Kernel: `Linux 6.18.64-1.qubes.fc41.x86_64`. Xen: `4.19.6` (`xen-hypervisor-4.19.6-7.fc41.x86_64`).
- Shipped dom0 packages:
  - `qubes-core-dom0-4.3.53-1.fc41.noarch`
  - `qubes-core-admin-client-4.3.36-1.fc41.noarch`
  - `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`
- Policy: the rules that `qvm/template-gui.jinja` writes for the test GUI domain with `admin-global-permissions: ro`. The unmodified `85-admin-backup-restore.policy` was in place too.

The 4.3.53 code predates `PROTECTED_TAG_PREFIXES`, which came with commit `1f590d4d`. So the live runs added `"backup-restore-"` to the equivalent `startswith()` check. That check is in `on_tag_set_or_remove()`. The sha256 of `qubes/ext/admin.py`:

- stock 4.3.53: `c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6`
- patched, the port to 4.3.53: `35b6868fb1aa71ccbd1b01a25394018c34d0bf4f1ca3758fcd39660d37624def`

### Unit tests and linters

The tests ran on `main` at `e4f81ba1` ([unit-3arm.log](unit-3arm.log)), with this command:

```sh
python3 -B -m pytest -v qubes/tests/ext_admin.py
```

Without the change, `test_002_backup_restore_tags_permission` fails, so 1 failed and 4 passed. With it 5 passed, and after the revert 1 failed and 4 passed again. `black -l 80 --check` and pylint (10.00/10) are clean.

## Trade-off and interactions

- `qvm-backup-restore --paranoid-mode` adds and removes these tags itself through the Admin API. It keeps working from dom0, as item 5 above shows. It would now be refused if started from a management qube other than dom0.
- Restored qubes get `backup-restore-in-progress` inside qubesd, from the `tag-created-vm-with` feature of the restore DisposableVM, which dom0 sets. The checks of `admin.vm.tag.Set` don't see that path.
- QubesOS/qubes-core-admin#1010, by the same author, skipped protected prefixes there when the creator is not dom0. Merged together with this change, it would have broken paranoid restore, and both appended a test to `qubes/tests/ext_admin.py`. #1010 was closed without a merge on 16 Dec 2026, so neither conflict is left.
- QubesOS/qubes-core-admin#1025 also edits `qubes/ext/admin.py`. It merged cleanly with this change (`git merge-tree`) when this was tested.

## Files

- [bm-arms123-complete.log](bm-arms123-complete.log): the three live runs on bare metal, with the five checks above in run 2.
- [unit-3arm.log](unit-3arm.log): the unit tests without the change, with it and after the revert, on `main` at `e4f81ba1`.
- [0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch](0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch): the posted commit.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
