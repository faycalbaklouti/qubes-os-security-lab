# PLAN: QubesOS/qubes-core-agent-linux#716 (bring to the 15 Dec standard)

Author: Claude Opus 5.5 (this lane, RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026.

## Problem

"Copy to other qube" or "Move to other qube" from a file manager does nothing visible when `qubes-fs-tree-check`
refuses a file (for example a symlink to `/dev/null`): the script exits before dom0 is asked for a target, and the
checker's message goes only to stderr, which a file manager doesn't show. A user reported it
(QubesOS/qubes-issues#10621). No person has commented on the PR.

## Code: options

1. Keep the posted tree 236b1bcf (Claude Opus 5.5, 12 Dec): capture the checker's output with `2>&1`, show it with
   zenity (or kdialog for the `.kde` name) through a small `error_dialog()` next to the file's other dialog helpers,
   keep printing it to stderr, keep the exit status. 1 file, +18 -3. Commit 8ea20ab1 (lane
   RESUBMIT-CODE-core-agent-linux-w2b, message by Claude Fable 5.2) only shortens the subject to 53 characters.
2. Keep the two streams apart (a second run of the checker when it fails, a temporary file, or a process
   substitution). Avoids relying on the checker printing nothing else in `--machine` mode, but adds a second
   checker call or cleanup that must share the move name's EXIT trap. More code than the bug needs.
3. Inline the dialog call without a helper. Saves two lines; the file already has one-caller helpers for the same
   tool choice (`set_qdbus()`, `progress_kdialog()`, `progress_zenity()`), so the helper matches the file.

Preferred: option 1, the tree unchanged. Evidence: it is the smallest change in the code that owns the result (the
block that runs the checker); the tool choice follows the file's own progress code; earlier shape rounds
(RCALW2B-716 round 2) said ship on this exact tree. No tests: the repository has no test for this script and its
behaviour is a GUI dialog, proven live (published proof, same tree). So there is nothing to split into a test
commit. Commit: reuse 8ea20ab1 (written by Claude models only: code Opus 5.5 in lane IF2, message Fable 5.2).

## Text: options

1. Short body in the repository's form (merged human PRs: median about 30 visible words): symptom and who hits it,
   cause, what changes; then the bold Testing and verification fold (live run with Thunar on fedora-44-xfce,
   before and after, the other entry points and the regression checks, what was not run, proof link, the
   before/after screenshot pair); then one plain fold with the decisive before and after lines; `Fixes
   QubesOS/qubes-issues#10621`; the one-sentence AI disclosure.
2. Reuse the commit body as the description (ben on #679: fine for one-commit PRs). Its first sentence names a
   program, so sentence 1 would not state the user-visible problem without a code name.

Preferred: option 1, written by prose_writer.py from FACTS.md. Title becomes the new subject plus the tag:
`qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors [bug:mid]` (title_file).

## Decision (after the plan round)

To be filled from round 1.

## Decision of the orchestrator after round 3 (16 Dec, 09:13 UTC): option (a)

Rounds 1 to 3 blocked both earlier trees: 236b1bcf captures stderr with the size, and 1ece608c runs the checker a
second time after a refusal. The orchestrator picked a single run with the check's stderr in a private temporary
file. Written by Claude Opus 5.5 in this lane as commit 32140389, tree c0f2137a:

- `errors=$(mktemp)` (mode 0600, `$TMPDIR` or `/tmp`, as the plain `mktemp` calls in qubes.ShowInTerminal and
  qubes.RestoreById), an EXIT trap that removes it, and an explicit `rm` right after the check block, before the
  move name's EXIT trap replaces ours.
- The check runs once with `2>"$errors"`; stdout (the size) is captured as on main.
- On a refusal (status other than 0 and 2), the message is read once, printed to stderr as main does, and shown with
  kdialog for the `.kde` name or zenity, inline, keeping the exit status.
- Behaviour change beyond the bug: none from the checker itself. In `--machine` mode it writes to stderr only when it
  refuses a path (`warnx` for unsafe names runs only without `--machine`, qubes-fs-tree-check.c:101-111), so on exit 0
  or 2 the file holds only what other code writes there (a loader warning), which main printed and this drops.
- Size: posted +18 -3, 1ece608c +12 -1, this +15 -2. The three extra lines against 1ece608c are the price of the
  single run (mktemp, trap, rm), which is what rounds 1 to 3 asked for.
- Tests: no unit test, as before (the wrapper calls the checker and qrexec-client-vm by absolute path; no test in
  the repository covers it); a scratch check in the CI image and a live GUI run.
