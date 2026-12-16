BLOCKING: none

NON-BLOCKING:
- Smallest fix | Escape qube text where it enters rich text and leave template operation output in its existing plain-text widget. The diff does only that.
- Ownership | `qubesmanager/utils.py:501-509` owns escaping. Its five callers are `Template.description` (`qvm_template_gui.py:214`), `backup_finished` (`backup.py:457`), `RestoreThread.run` (`restore.py:80`), `__fill_vms_list__` (`restore.py:207`) and `update_log` (`restore.py:291`). `qvm_template_gui.py:620-624` appends only the fixed error label. No duplicated filtering or scheduling.
- Reuse | Searched for HTML escaping, Qt text conversion, `setPlainText`, `append_output` and dialog fixtures. No existing helper escapes display text. `get_path_from_vm` validates paths. The tests reuse `qapp`, `test_qubes_app` and `backup_dlg`.
- Deletions | None. All four tests check rendered text rather than guards. The plain-input cases catch visible escape sequences, and `test_restore.py:78-82` checks that only errors remain red. Both package entries are necessary for the new test module.
- Scope | Descriptions and restore errors retain whitespace that rich text previously collapsed. No changes to operators, defaults, operation results or existing tests. The list-fetch warning remains untouched.
- Shape check | Tree `7373e7247d0015fd3c6944c898d9a2a1a139b81d` passed with one size warning. The 35 changed non-test lines cover five distinct display sites, one shared conversion and the separate progress dialog. Removing any of those leaves an affected path untreated. `git diff --check` passed. I did not rerun the GUI suite.

CHOICE: n/a

VERDICT: ship
