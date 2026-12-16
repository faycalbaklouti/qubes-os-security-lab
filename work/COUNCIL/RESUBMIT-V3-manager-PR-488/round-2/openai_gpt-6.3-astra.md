BLOCKING:
- `qubesmanager/qvm_template_gui.py:804-805` | The list-fetch warning already displays stderr literally. The live proof records `text (0)` in all three runs, and `RESPONSES.md` calls this precautionary. The translated prefix ends with a newline before stderr. | Drop this hunk and the corresponding paragraph from the first commit message. Keep the five escaping calls and the plain-text install output.

NON-BLOCKING:
- Smallest fix | Escape qube text where it enters rich text and append the fixed red error line without reparsing the install output. The list-fetch hunk goes beyond that.
- Ownership | `qubesmanager/utils.py:501-509` owns escaping and whitespace preservation. The callers are `Template.description` at `qvm_template_gui.py:214`, `QvmTemplateWindow.refresh` at `:804`, `BackupVMsWindow.backup_finished` at `backup.py:457`, `RestoreThread.run` at `restore.py:80`, `RestoreVMsWindow.__fill_vms_list__` at `:207` and `update_log` at `:291`. `TemplateInstallProgressDialog.install` at `qvm_template_gui.py:620-624` already owns the plain-text buffer. No duplicate escaping or scheduling.
- Reuse | Searched the base for `escape`, `toHtmlEscaped`, `mightBeRichText`, `pre-wrap`, `setTextFormat` and the dialog fixtures. No existing escaping helper fits. Keep `setPlainText`, `test_qubes_app`, `backup_dlg` and the shared rendering fixture. `get_path_from_vm` validates paths, not display text.
- Tests | Delete none. The recorded revert fails all four markup cases. The plain cases catch visible entity escaping, and the log test checks that only errors are red. None merely exercises a guard. Keep both package entries for `test_restore.py`.
- Other changes | The span preserves line breaks and spaces, and the install dialog retains its existing plain output on failure. No operators, defaults or existing tests change. The Template Manager paths have live coverage only; the CI environment lacks `qui`.

CHOICE: n/a
VERDICT: shrink
