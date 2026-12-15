# QUBSD-14-pr14-rebase (judge JQ10)

Posted 12 Dec ~16:30Z.
- Live check: #14 had no reviews/comments, head 86d7cc8; upstream main still ff1a077 and xephyr-xclip.c release branch still sets ctrl_dn/shift_dn = 1.
- Commit e818bf6 from the bundle re-signed with C639016166787AC6 (good signature) -> 286891d (parent ff1a077, author faycalbaklouti noreply, message unchanged).
- Force-pushed with --force-with-lease (expected 86d7cc8) to faycalbaklouti/quBSD fix/host-eval-and-xephyr-clipboard. PR now 1 commit, 1 file, +2/-2, mergeable_state clean.
- Title: `xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]` (changed from proposed [bug:low]).
- Priority call: sec:low. The broker exists to release the clipboard only on an explicit paste; with the bug, after one Ctrl press any plain `v` in the focused nest opens the 50 ms gate, so a client in that nest gets the clipboard without the user pasting. Demonstrated with the real daemon (Xvfb + Xephyr + xdotool, 3/3). Low because it needs a prior copy, the nest focused and the user typing v/Insert in it.
- Body: lane's pr14-body.md with one sentence changed in para 1 to state that effect precisely (PASTE_XI_MS 50 ms). Kept the honest chflags -fRh note, proof 05c121f, folds, `Refs #13`, `Written with AI assistance.` last. Final text: JQ10/pr14-body.final.md
- URL: https://github.com/BawdyAnarchist/quBSD/pull/14
- Local shallow clone and bundle deleted.
