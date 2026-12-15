BLOCKING:
- `qubes-rpc/qvm-copy-to-vm.gnome:68-74,86` | `error_dialog()` has one caller and no state of its own. The repository already selects dialog programs inline in [qvm-open-in-vm:94-101](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/qvm-open-in-vm#L94-L101). | Inline the existing dialog selection in the failure block. Keep the protection against a failed dialog overriding the checker's exit status.

NON-BLOCKING:
- The smallest fix is to display the checker's diagnostic on fatal errors while preserving stderr and the exit status. | The diff does that, with the unnecessary wrapper above.
- `qubes-rpc/qvm-copy-to-vm.gnome:79-91` owns the checker's result and service selection. Lines 69 and 71 repeat the desktop and program checks at lines 102 and 104. | Keep both selections. Only the KDE progress bar needs `set_qdbus`; requiring it for an error dialog would exclude working installations.
- I searched for `error_dialog`, `gui_fatal`, `zenity`, `kdialog`, `qubes-fs-tree-check`, `allow-all-names` and `TestFilecopy`. | `gui-fatal.c:54-61` provides a C function, not a shell helper. `qvm-copy:100-108` already follows the same status convention. `qubesagent/test_tools.py:15-37` exercises the transfer binaries directly, bypassing this script.
- `qubes-rpc/qvm-copy-to-vm.gnome:77-78` says failure produces only an error message. `qubes-fs-tree-check.c:304-307` checks for stream errors after printing the size. | Drop the absolute claim about failure output. The exit status determines how the captured output is used.
- No other branches or tests warrant removal. | No tests were added or changed, so none exercise only a guard. The status comparison, service defaults, progress selection and move cleanup remain unchanged. The new `2>&1` captures stderr, which the fatal path prints again before displaying the dialog.

CHOICE: n/a
VERDICT: shrink
