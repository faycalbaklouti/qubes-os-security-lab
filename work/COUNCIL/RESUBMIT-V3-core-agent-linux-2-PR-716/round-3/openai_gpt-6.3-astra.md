BLOCKING:
- `qubes-rpc/qvm-copy-to-vm.gnome:75-78` | Remove the second tree walk. Lines 69-70 already run the same checker with identical arguments. If a refused symlink disappears from a selected directory between walks, the second check can succeed and leave the dialog empty. A late refusal also repeats the entire preceding traversal. | Show the diagnostic from the check that failed and retain its exit status. Deleting the second invocation alone cannot achieve this.

NON-BLOCKING:
- The smallest fix is to display the original checker's error on fatal failure. The diff exceeds that scope by repeating validation. | Keep the failure handling in the script's top-level block at `qubes-rpc/qvm-copy-to-vm.gnome:69-87`, which owns the status and service selection.
- Dialog selection at `qubes-rpc/qvm-copy-to-vm.gnome:79-82` repeats the availability checks at lines 98-101. | Keep both dialog branches. Only progress reporting requires `set_qdbus`.
- Searched for `qubes-fs-tree-check`, `kdialog`, `zenity`, `show_error`, `error_dialog` and file-copy fixtures. `qubes-rpc/gui-fatal.c:16-50` provides C-only dialogs. `qubesagent/test_tools.py:27-38` bypasses the wrapper. | No existing shell helper or applicable fixture to reuse. No tests to delete or guard-only assertions.
- The status comparison, service defaults, move trap and existing tests are unchanged. The extra traversal occurs even when neither dialog program is installed. | Remove the repeated check identified above. Keep the original exit status and status-2 handling.

CHOICE: n/a
VERDICT: shrink
