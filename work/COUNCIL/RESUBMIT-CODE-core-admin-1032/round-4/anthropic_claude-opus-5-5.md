1. The smallest fix is to add `"backup-restore-"` to `PROTECTED_TAG_PREFIXES`. Then only dom0 can set or remove these tags through `admin.vm.tag.Set` and `admin.vm.tag.Remove`. The diff does only that. The rest of the `qubes/ext/admin.py` hunk (lines 53-59) is the layout black `-l80` forces: the one-line tuple would be 93 columns. The only other change is one unit test.

2. `AdminExtension.on_tag_set_or_remove()` owns the state (`qubes/ext/admin.py:117-128`), and the diff changes only the constant it reads. Nothing in the diff computes, filters or schedules the same thing a second time. `startswith(PROTECTED_TAG_PREFIXES)` is at one place on `main` and one place on the tree (`admin.py:122`). The internal path that tags restored qubes is `on_tag_add()` through `tag-created-vm-with`, which adds `backup-restore-in-progress`. The diff doesn't touch it, and it doesn't go through the permission event, so it still works. The commit message's sentence "qubesd still adds backup-restore-in-progress itself" matches that code.

3. Code: the existing `PROTECTED_TAG_PREFIXES` tuple and its handler. fepitre extended the same tuple for guivm, audiovm and relayvm in 1f590d4d, and this diff follows that pattern exactly. Tests: `TC_50_Admin` in `qubes/tests/ext_admin.py` and the dom0 mock pattern of `test_001_derived_tags_permission` (`mock.MagicMock(spec=qubes.vm.adminvm.AdminVM)`). I searched for:
   - `backup-restore` and `PROTECTED_TAG_PREFIXES` across the tree (`85-admin-backup-restore.policy`, `qubes/ext/backup_restore.py:37`, `Makefile`, the spec);
   - `tags.add` and `in-progress` in `qubes/api/admin.py`;
   - the history of the tuple and its test with `git log -S'relayvm-'`.

4. Nothing needs to be deleted. `test_002_backup_restore_tags_permission` (`ext_admin.py:88-97`) calls the handler directly, as `test_000_tags_permission` and `test_001` do. Here the handler's refusal is the behaviour being fixed, so this isn't a test of a mere guard. It fails on `main` 54618967 and passes on tree a9842ffc (`arms.txt`, arm1 and arm2). It is a near copy of `test_001`'s loop. Adding `"backup-restore-mgmt"` to `test_001`'s tag tuple would be about 4 lines instead of 11. That is only an option, not a requirement: `test_001` is named for derived tags, `created-by-` already has its own `test_000`, and I found no linked maintainer comment that asks for either form.

5. Public behaviour changes for a qube other than dom0, including the paranoid restore disposable and a GUI domain allowed `admin.vm.tag.Set` on itself:
   - `admin.vm.tag.Set` and `admin.vm.tag.Remove` with a `backup-restore-*` argument now return PermissionDenied ("Request refused"), even where policy allows them.
   - A paranoid restore of a backup whose qube carries a `backup-restore-*` tag stops at that tag, and the commit message says so.
   - No default or operator changes, and no existing test changes.

   One thing outside the diff: QubesOS/qubes-core-admin#1010 as posted must not be merged unchanged together with this change. That is already in FACTS.md for the PR text.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/ext_admin.py:88-97` repeats the loop of `test_001_derived_tags_permission` | optionally add `"backup-restore-mgmt"` to `test_001`'s tag tuple, which black will split across lines, and delete `test_002`. Keeping `test_002` is also fine, because `created-by-` already has its own test.
- The commit message says the restore stops at that tag but not what is left behind | the PR text, not the commit, should say that the qube exists afterwards without the tag and without its data, as RESPONSES round 3 planned. The companion client skip stays its own tracker item.

CHOICE: n/a

VERDICT: ship
