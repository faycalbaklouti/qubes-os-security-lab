BLOCKING: none

NON-BLOCKING:
- Smallest fix | Allow the restore disposable to read the two global template defaults from dom0. The production diff does only that.
- State ownership | `qubes/app.py:1209,1236` holds the defaults. `BackupRestore.restore_info_verify()` in `qubesadmin/backup/restore.py:1716-1733` selects the applicable default. `qubes-rpc-policy/85-admin-backup-restore.policy:17-18` authorizes each distinct read once. No selection logic or scheduling is duplicated.
- Existing helpers | I searched the policy directory for matching grants and the backup integration modules for existing fixtures. `BackupTestsMixin` provides `create_backup_vms`, `fill_image_vm`, `make_backup`, `remove_vms` and `vm_checksum`. `backupdispvm.py:77` supplies the paranoid restore helper. The new test reuses them.
- Deletions | None. `qubes/tests/integ/backupdispvm.py:167-191` checks the replacement template and restored private data, not a guard. The recorded stock, rebuilt and stock-again runs show failure, success and failure respectively.
- Scope | Keep `+default_dispvm` at policy line 18. The separate disposable restore logs show that denying this read aborts the entire restore. Allowing it lets other qubes restore while disposable creation remains denied. Neither default value, existing option semantics nor existing tests change.
- Reviewed tree | `5adf741151a9fb1be858a96f92f698c48936e01a`, verified against the local checkout.

CHOICE: n/a

VERDICT: ship
