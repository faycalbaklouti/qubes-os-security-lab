1. Capture stderr from `qubes-fs-tree-check` in `qubes-rpc/qvm-copy-to-vm.gnome` and display it with `kdialog` (for `.kde`) or `zenity` while still printing it to stderr before exiting on non-0/non-2 status. Yes, the diff does only that (1 file, 18 insertions, 3 deletions), with one helper function matching the file's layout and a two-line comment documenting the `--machine` output invariant.

2. `qubes-rpc/qvm-copy-to-vm.gnome` owns the graphical pre-copy check and dialog dispatch for all four installed entry points (`qvm-{copy,move}-to-vm.{gnome,kde}`): lines 79-91 own invoking `qubes-fs-tree-check`, interpreting exit status 0 vs 2 vs failure, and aborting; `error_dialog()` (lines 68-74) owns selecting and invoking the error dialog tool. Repeated check across the file:
   - `qubes-rpc/qvm-copy-to-vm.gnome:69` and `:71` (`error_dialog()` checks `*.kde` with `kdialog`, then falls back to `zenity`).
   - `qubes-rpc/qvm-copy-to-vm.gnome:102` and `:104` (existing progress-bar dispatch checks `*.kde` with `kdialog` and `set_qdbus`, then falls back to `zenity`).
   The two sites are mutually exclusive in execution (`error_dialog()` exits before line 91) and have different requirements (`progress_kdialog` also requires `set_qdbus`). `qubes-fs-tree-check` itself is invoked once in this file (lines 79-80); the sibling check in `qubes-rpc/qvm-copy:100-108` is CLI-only and needs no dialog.

3. None is directly reusable from shell. Searched the repository for `zenity`, `kdialog`, `notify-send`, `xmessage`, `dialog`, `gui_fatal`, `gui-fatal`, `qubes-fs-tree-check`, and `qvm-copy`/`qvm-move`, and inspected `qubes-rpc/` and `qubesagent/test_*.py` plus `run-tests`:
   - `qubes-rpc/gui-fatal.c` (`produce_message()`/`gui_fatal()`) is a C helper compiled into `qfile-agent`, `qfile-unpacker`, `qopen-in-vm`, and `tar2qfile`, not a standalone executable callable from bash.
   - `qubes-rpc/qvm-open-in-vm:94-97` (`zenity --question` / `kdialog --yesno`), `qubes-rpc/vm-file-editor.c:212-215` (`kdialog --sorry` / `zenity --error`), `qubes-rpc/qvm-actions.sh:38-73` (`zenity --notification`), `package-managers/qubes-download-dom0-updates.sh:126` (`zenity --info`), and `qubesagent/firewall.py:294` (`notify-send`) are all inline call sites for specific commands, not shared shell helpers.
   - `qubesagent/test_*.py` (`test_firewall.py`, `test_getimgrgba.py`, `test_tools.py`, `test_vmexec.py`, `test_xdg.py`) has no test fixture covering `qvm-copy-to-vm.gnome` or `qubes-fs-tree-check`.

4. None as blocking removals. Every hunk and branch serves the fix: `error_dialog()` matches this file's convention of putting single-caller helpers above the main flow (`set_qdbus()` in https://github.com/QubesOS/qubes-core-agent-linux/pull/476 commit `5043a45b`, `progress_kdialog()` and `progress_zenity()` in https://github.com/QubesOS/qubes-core-agent-linux/pull/319 commit `e392424b`), `--no-markup` is needed because `simple_strvis()` in `qubes-rpc/qubes-fs-tree-check.c:25-72` leaves `<`, `>`, and `&` unescaped, `|| :` keeps `set -e` from overriding `$status` if the dialog fails or is dismissed, and lines 77-78 document the `2>&1` assumption. No tests are added or changed in the diff, so no guard-only tests exist.

5. Behaviour differences beyond showing the error box on checker failure:
   - Synchronous wait on failure: the script now waits for the user to close the dialog before exiting (affecting synchronous callers such as `qubes-rpc/caja/qvm_copy_caja.py:34` and `qvm_move_caja.py:34`, which already block on the normal copy flow, or terminal invocations).
   - Merged stdout/stderr capture (`2>&1`): `size` now receives any stderr emitted by `qubes-fs-tree-check` on exit 0 or 2. Current `qubes-rpc/qubes-fs-tree-check.c:102-114` suppresses warnings in `--machine` mode, so normal output is unchanged, but any unexpected stderr output on a succeeding run would break `size` arithmetic.
   - Empty-output failure edge case: if `qubes-fs-tree-check` exits non-0/non-2 without writing anything (for example, killed by a signal), `printf` writes a blank line to stderr and the dialog opens with empty text instead of silent exit.
   - Missing `kdialog` diagnostic under `*.kde`: on failure without `kdialog`, `type kdialog >/dev/null` prints its not-found message to stderr before falling back to `zenity` (matching existing line 102).
   - Unchanged: exit status propagation, CLI `qvm-copy`/`qvm-move`, qrexec service selection (`qubes.Filecopy` vs `qubes.Filecopy+allow-all-names`), move deletion trap (line 95), packaging, and existing tests.

BLOCKING: none

NON-BLOCKING:
- `qubes-rpc/qvm-copy-to-vm.gnome:68-74` (`error_dialog()` has a single caller at line 86) | Keep as-is to match the file's single-caller helpers (`set_qdbus`, `progress_kdialog`, `progress_zenity` from https://github.com/QubesOS/qubes-core-agent-linux/pull/476 and https://github.com/QubesOS/qubes-core-agent-linux/pull/319), or inline into lines 84-88 to save 4 lines if a maintainer prefers less indirection.
- `qubes-rpc/qvm-copy-to-vm.gnome:70` (`kdialog --error` vs `kdialog --sorry` in `qubes-rpc/gui-fatal.c:46` from https://github.com/QubesOS/qubes-core-agent-linux/pull/476 commit `dac51d1f` and `qubes-rpc/vm-file-editor.c:212`) | Leave as-is unless a maintainer asks to match `gui-fatal.c`'s flag.

CHOICE: n/a

VERDICT: ship
