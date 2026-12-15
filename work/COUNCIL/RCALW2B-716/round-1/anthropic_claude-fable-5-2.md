**Reviewed tree:** `236b1bcf232bdbbb849a5679cb37c14f76980d71` (commit 8ea20ab1 on main 573c5c05). The artifact's diff is byte-identical to that commit. Shellcheck with CI's flags is clean on the script. I also ran the base and head script against a stubbed checker and stubbed zenity/kdialog.

**1. Smallest change.** Capture the checker's stderr and, when it exits with a status other than 0 or 2, show that text in a dialog before exiting with the same status. The diff does that and nothing else. The one part beyond a bare zenity call is the kdialog branch for the `.kde` name (2 lines). It earns its place:
- `debian/control` lists zenity in no package, while `qubes-rpc/kde/qvm-copy.desktop:7` runs the `.kde` name.
- Merged code already falls back to kdialog for errors in this copy path (`gui-fatal.c:45-46`, commit dac51d1f).

**2. Owner.** The top-level block of `qubes-rpc/qvm-copy-to-vm.gnome` (lines 79-91) runs the checker and decides between exit and continue. The message text belongs to `err()`/`errx()` in `qubes-fs-tree-check.c`.
- Capture: one place, lines 79-80, handed on at line 91.
- Error exit: one place, lines 84-88.
- Dialog tool choice: lines 69 and 71 repeat lines 102 and 104. `[[ $0 == *.kde ]]`, `type kdialog >/dev/null` and `type zenity >/dev/null` are each 1 place on base, 2 on head. The conditions aren't the same: line 102 also needs `set_qdbus`. Only one of the two sites runs per call, because the error path exits at line 87.
- Nothing is filtered or scheduled.
- The sibling `qubes-rpc/qvm-copy:100-108` leaves the error on the terminal, which is right for a command-line tool, and is untouched.

**3. Existing helpers.**
- `gui_fatal()` (`gui-fatal.c:54`) is C only. It is linked into qfile-agent, qopen-in-vm, qfile-unpacker and tar2qfile (`qubes-rpc/Makefile:31,38-41`) but not into qubes-fs-tree-check (`Makefile:33-34`). It has no shell entry point, and it appends `strerror(errno)` (line 23), which is wrong for `errx()` messages.
- Shell code calls the tools inline (`qvm-open-in-vm:94-97`, `qvm-actions.sh:38`); there is no shared shell dialog helper.
- The nearest idiom is this script's own choice at lines 102-104, and `error_dialog` follows it.
- There is no test fixture for shell scripts here (`qubesagent/test_*.py` only).
- Searched:
  - `grep -rnE 'zenity|kdialog|notify-send|gui_fatal|gui_nonfatal|error_dialog'` over the tree;
  - `grep -rnE 'qvm-(copy|move)-to-vm\.(gnome|kde)'` for callers;
  - `qubes-rpc/Makefile` for `gui-fatal` and `fs-tree-check`;
  - the RPM spec, `debian/control` and `PKGBUILD.in` for zenity and kdialog;
  - `git log` of the script and of `gui-fatal.c`;
  - PR 716 and qubes-issues#10621, which have no maintainer comments.

**4. What I would delete.** Nothing. Each candidate, checked:
- **kdialog branch (lines 69-70):** keep, for the reasons in answer 1.
- **`error_dialog` as a function with one caller:** keep. `set_qdbus`, `progress_kdialog` and `progress_zenity` each have one caller too, and one `|| :` covers both tools.
- **`|| :` (line 86):** needed. With a zenity stub that exits 1, the script still exits with the checker's status 3.
- **`printf` (line 85):** keeps the message on stderr, as on base.
- **Comment (lines 77-78):** states the invariant `2>&1` relies on. It holds in `qubes-fs-tree-check.c:102-112` and `304-308`.
- **`output` and line 91:** capturing straight into `size` would save 2 added lines, but an error text would then sit in a variable called `size`. Keep.
- **Tests:** none in the diff, so none exercises a guard.

**5. Changes beyond the bug.**
- The checker's stderr on status 0 or 2 no longer reaches the script's stderr; it lands in `size`. The checker at this commit writes none in machine mode. With a stub that prints one stderr line and exits 0, base copies and exits 0, while head starts the copy, fails in the progress arithmetic and exits 1.
- On an error the script now waits for the dialog to be dismissed before it exits; the exit status is unchanged.
- The status 2 path makes the identical qrexec call on base and head.
- The move trap is set at line 95, after the error exit, so nothing is deleted on a refused move.
- The `.gnome` name with kdialog but no zenity still shows nothing, the same rule as the progress bar.
- No operator, default or existing test changes.

BLOCKING: none

NON-BLOCKING:
- `2>&1` at line 80 ties the copy to the checker staying silent on stderr when it succeeds (stub result in answer 5) | no change by removal is possible; keep the comment at lines 77-78, which is what tells the next editor of `qubes-fs-tree-check.c`.
- `style-check --kind commit-msg` gives one WARN, that the prefix `qvm-copy-to-vm.gnome:` isn't among the repository's usual ones | no change; 15 earlier commits on this file use exactly that prefix (254312c8, 0ad16b27, 34002982 and others). Put that sentence in the lane note.
- `style-check --kind shape` reports 0 changed code lines because it doesn't count `.gnome` as code | record the real figure in the note: 18 added, 3 removed, under the 30-line mark.
- `kdialog --error` at line 70, while both merged error dialogs use `kdialog --sorry` (`gui-fatal.c:46`, `vm-file-editor.c:212`) | no change needed for this tree; if the file is touched again for another reason, `kdialog --sorry "$1"` matches merged code.
- The PR title still carries the old 65-character subject | when this commit replaces ea469216, set the title to the new subject plus `[bug:mid]`.

CHOICE: n/a

VERDICT: ship
