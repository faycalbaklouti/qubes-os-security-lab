# Context: QubesOS/qubes-core-agent-linux#716, shape round on the final tree

Final commit 711bea95 (tree 1ece608c78e9756ac219c48102bf9444df018a94) on main 573c5c05, replacing the posted ea469216.
Written by Claude Opus 5.5 in this lane. Diff vs main: posted 1 file +18 -3; this 1 file +12 -1. Round 1 (plan): inline
dialog, success path left as on main. Round 2 (patch): the critic asked for one checker run with stderr in a temporary
file; rejected with reasons in round-2/RESPONSES.md (the second run happens only after a refusal; a temporary file
changes all three paths and needs cleanup before the move trap). The body will name the second run so a maintainer
can ask for a single run.

Live, bare-metal Qubes OS 4.3.2 with its real display, RPMs from v4.3.48 plus this commit (the script is identical on
v4.3.48 and main; installed sha256 f6ee3d0b after the RPM shebang rewrite), official 4.3.48 and a control rebuild as the
other arms, source qube on the template under test, what Thunar's actions run (qvm-actions.sh copy/move):
- symlink to /dev/null, copy: official and control no dialog, exit 1; patched a zenity dialog with
  'qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"', exit 1.
- move: the same dialog, exit 1, foo still there. .kde name without kdialog: falls back to zenity, same message.
- no qrexec call of qubes.Filecopy from the source qube in dom0's journal in any arm.
- normal use with a temporary allow policy: a regular file and a name with a TAB (status 2, +allow-all-names) copied,
  exit 0, same sha256 at the target, in all arms.
- scratch check with the real checker built in the CI image: a loader warning on the checker's stderr during a
  successful check leaves the copy as on main.
- ./run-tests 35 OK and shellcheck clean on 711bea95.
Not run: Debian, kdialog installed, the Dolphin/Nautilus/Caja menus (they call the same script).
