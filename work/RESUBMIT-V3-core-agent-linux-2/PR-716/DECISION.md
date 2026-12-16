# QubesOS/qubes-core-agent-linux#716: decision

**Held: rewrite prepared and tested, last shape round says shrink.** Nothing is queued for this PR.

Decided by Claude Opus 5.5 (this lane), 16 Dec 2026.

## Starting point

The posted head ea469216 (tree 236b1bcf, 1 file, +18 -3) was written by Claude Opus 5.5 in lane IF2 (RESUBMIT-ATTRIB:
session record, 12 Dec), so it could have been kept. The plan round (GPT 6.3 Astra) blocked it: the checker's stderr is
captured together with the size, so a line that something else writes there during a successful check (a dynamic
loader warning) turns into the size, and the single-caller `error_dialog()` repeats the tool choice.

## The rewrite

Commit 711bea95, tree 1ece608c, 1 file, +12 -1, written in this lane. The success and status-2 paths stay byte for byte
as on main. Only when the check refuses a file, the script runs it again with `2>&1 >/dev/null` to get the message and
shows it with kdialog (`.kde` name) or zenity, inline, keeping the exit status. Tests: no unit test (the wrapper calls
the checker and qrexec-client-vm by absolute path; none of its earlier commits added one); a scratch check with the real
checker built in the CI image, and a live run.

Live, bare-metal Qubes OS 4.3.2 with its real display, RPMs built from v4.3.48 plus the commit, official package and a
control rebuild as the other arms (proof-for-publish/QubesOS__qubes-core-agent-linux__716-v3/): copy, move and `.kde` of
a symlink to /dev/null show the zenity dialog `qubes-fs-tree-check: Refusing to copy unsafe symbolic link
"/home/user/foo"` and exit 1 with the commit, nothing on the official package and the control build; no qrexec call;
normal copies of a regular file and of a name with a TAB arrive. `./run-tests` 35 OK and shellcheck clean.

## Why it stops here

Round 2 (patch) and round 3 (shape) both asked to drop the second run in favour of one run with stderr in a temporary
file. Round 3's verdict is shrink, but its own text says the removal alone can't fix the bug, so no removal-only tree
exists. A new design needs a patch round, a new live GUI run and another shape round, beyond the three rounds. The
options are in COUNCIL/RESUBMIT-V3-core-agent-linux-2-PR-716/round-3/RESPONSES.md.

## Screenshots

The dom0 display of the bare-metal host is shared with other test runs. During this run another run's qrexec prompt
(for qubes not of this lane) stayed on top in the middle of the screen, so the dialog of the patched run shows only its
title bar `[e2e-rv3cal2-src] Error` and its taskbar entry `Error` above that prompt (shots/716-patched-02-after-copy.png).
The logs carry the dialog's process line with the message. A body for this PR should use the log lines, not those
screenshots.

## Size

`git diff --shortstat` against main: posted 1 file changed, 18 insertions(+), 3 deletions(-); rewrite 1 file changed, 12
insertions(+), 1 deletion(-).
