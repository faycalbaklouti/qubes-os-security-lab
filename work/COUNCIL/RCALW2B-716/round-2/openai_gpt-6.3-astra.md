BLOCKING: none

NON-BLOCKING:
- The smallest fix is to show the checker's diagnostic before the graphical copy or move exits, preserving stderr and the exit status. | The diff does only that.
- `qubes-rpc/qvm-copy-to-vm.gnome:79-91` owns the checker result and service selection. `error_dialog()` at lines 68-74 owns error presentation. Lines 69 and 71 repeat the availability checks at lines 102 and 104, respectively. | Keep both sites. Only the progress bar needs `set_qdbus()`, and the two paths are mutually exclusive.
- I searched for `error_dialog`, `gui_fatal`, Zenity and KDialog invocations, checker callers and file-copy fixtures. `gui-fatal.c:16-61` is C-only. `qvm-open-in-vm:94-101` asks a confirmation question. `qubesagent/test_tools.py:15-38` exercises the transfer binaries directly. | No existing shell helper or fixture covers this failure.
- `error_dialog()` has one caller, consistent with the [merged progress helpers](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/qvm-copy-to-vm.gnome#L41-L66). | Delete no hunks or branches. Keep `|| :` at line 86 so a dialog failure cannot replace the checker status under `set -e`. No tests were added or changed, so none exercise only a guard.
- The failure path now waits for the dialog to close. The combined capture relies on machine mode suppressing warnings (`qubes-rpc/qubes-fs-tree-check.c:102-112`). | Keep the explanatory comment. The status comparison, service defaults, progress handling and move cleanup remain unchanged. `bash -n` and `git diff --check` passed on tree `236b1bcf232bdbbb849a5679cb37c14f76980d71`.

CHOICE: n/a

VERDICT: ship
