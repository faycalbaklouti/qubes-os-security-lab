1. The smallest fix is to let the restore disposable read the two global properties that `restore_info_verify()` reads before it looks at `--ignore-missing` or `--skip-broken` (client `qubesadmin/backup/restore.py:1716-1720`). Those are `default_template`, and `default_dispvm` for a disposable. Commit `e0c455bb` does only that: two `admin.property.Get` rules with destination `dom0` and one `##` comment line, in `qubes-rpc-policy/85-admin-backup-restore.policy:16-18`. `default_dispvm` is the other branch of the same `if`. The live case D1 (`default_dispvm` set, stock exits 1, rebuilt exits 0) shows it is needed and not extra. Commit `40d5aff1` is the regression test. It fails on the stock package and passes on the rebuilt one (`26-integ-r2-*.log`: FAIL, ok, FAIL, with the `admin.property.Get+default_template ... denied` journal line).

2. The state is owned by the policy file `qubes-rpc-policy/85-admin-backup-restore.policy`, the restore disposable's allow-list. The decision it controls is made in the client's `restore_info_verify()`, which isn't touched. Only one place in the diff grants these reads: `85-admin-backup-restore.policy:17-18`. Nothing else in the diff computes, filters or schedules the same thing. The test (`qubes/tests/integ/backupdispvm.py:167-191`) only exercises those lines. qubesd already limits the call to dom0 (`qubes/api/admin.py:207-213`, `dest_adminvm=True, scope="global"`). So `dom0` as destination is the only form that means anything, and the rule adds no second filter.

3. Searched in the shipped tree:
   - **Fixtures:** `BackupTestsMixin` in `qubes/tests/integ/backup.py`. The test reuses `create_backup_vms()` and its "custom" qube, whose template is the fixture's own `template` (`backup.py:162-177`). It also reuses `fill_image_vm()` (`:114`), `vm_checksum()` (`:306`), `make_backup()` (`:200`) and `remove_vms()` (`:224`).
   - **Option forwarding:** the module's `restore_backup(options=...)` (`backupdispvm.py:96-99`, from #959) is used to pass `ignore_missing`. The client maps that to `--ignore-missing` (`qubesadmin/backup/dispvm.py:96`), and the tool maps it to `use_default_template` (`qvm_backup_restore.py:298`). So the template assertion checks the real behaviour.
   - **Backup transport:** the `dd of=` / `dd if=` pair is copied from `test_110_send_to_vm_command` (`backup.py:745-763`).
   - **Missing-template expectation:** `test_010_selective_restore` (`backup.py:519-556`) already expects `default_template` when a template is excluded. It can't be reused here. It runs only in dom0 mode and removes the template from the restore info after `restore_info_verify()`, so it never reaches the refused read. The disposable-mode `restore_backup()` override accepts `manipulate_restore_info` but never uses it (`backupdispvm.py:77-111`).
   - **Policy tests:** none exist. `git grep backup-restore` under `qubes/tests` only finds the integration module. No helper or constant is duplicated.

4. I would delete nothing. Each line of the test does one job:
   - Lines 173-174 (fill the private volume, hash it) and 191 (compare hashes) check that the data came back, not only that an empty qube was created. That is how the module checks every restore (`assertCorrectlyRestored`).
   - Line 190 checks the template substitution, which is the behaviour the fix enables.

   No test exercises a guard instead of a behaviour. The one test asserts the restore's result (the qube exists, its template is the default, the volume hash matches), not the policy decision. The stock arm fails earlier, inside `restore_backup()`, with the user-visible error.

5. Beyond the bug:
   - **Public behaviour:** a qube tagged `backup-restore-mgmt` can read the names of the system's default template and default disposable template. It can already list every qube and read their `provides_network` and `template_for_dispvms`. Other global properties stay refused (`policy-eval.txt`: `default_netvm`, `default_kernel`, `Set` refused; live probe: `default_netvm` and `clockvm` refused).
   - **Operators, defaults, existing tests:** no operator or default changes, and no existing test or helper is edited.
   - **openQA cost:** one more paranoid restore per tested template, about 3.5 to 5 minutes going by the runs.
   - **Backport:** the policy commit cherry-picks cleanly onto `release4.3`. The test commit conflicts there, because `restore_backup()` on that branch doesn't forward options (`cherry-pick-4.3.log`).

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/integ/backupdispvm.py:189` reads `self.app.domains[vm_name]` without first checking that the qube exists, so a missing qube gives a test error instead of a failure. | No change. The test is red either way, and round 3 already answered this in `RESPONSES.md`.
- The test covers only the `default_template` branch. `default_dispvm` is covered by the live runs D1/D2 and case 3. | No code change. The PR text should say so in one line, which FACTS.md already plans.
- Commit 2, line 4: the S11 warning on `--ignore-missing` is a false positive (the hyphens belong to the option name). | Leave it.

CHOICE: n/a

VERDICT: ship
