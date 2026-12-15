# QubesOS/qubes-core-agent-linux#716: decision

**Keep the code.** The tree stays 236b1bcf232bdbbb849a5679cb37c14f76980d71, the tree of the posted head ea469216.
Only the commit subject changes: it was 65 characters, above this repository's 63, and is now
"qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors" (53; commit 8ea20ab1, same author, unsigned). The PR title
follows the subject.

Decided by Claude Fable 5.2 as code author on 14 Dec 2026. The change itself was written by Claude Opus 5.5 on 12 Dec.

## What the PR is for

A user reported it (QubesOS/qubes-issues#10621): "Copy to other qube" from a file manager does nothing when
`qubes-fs-tree-check` refuses a file, for example a symlink to /dev/null. The script exits before dom0 is asked for a
target, and the error goes only to stderr.

## Why the code stays

1. Owner. The block of `qubes-rpc/qvm-copy-to-vm.gnome` that runs the checker (lines 79-91) holds its result and
   decides whether the copy goes on. It is the place that drops the error today. All four graphical entry points are
   this one file (qubes-rpc/Makefile lines 57-61).
2. What it reuses. zenity and kdialog, chosen the way this script already chooses them for the progress bar (lines
   102-104). The repository's other dialog code can't be called from a shell script: `gui_fatal()` is C
   (gui-fatal.c), and qvm-open-in-vm has an inline question, not a helper.
3. Siblings. The command-line `qvm-copy` has the same check (lines 100-108) and needs no dialog: its stderr is the
   user's terminal.
4. Size. 1 file changed, 18 insertions, 3 deletions. A dialog needs the message, so the checker's stderr has to be
   captured; the rest is the tool choice and the three lines that print, show and exit.
5. One place per idea. The tool choice (`*.kde` with kdialog, else zenity) is 1 place on base and 2 on head. The two
   can't share code: the progress bar also needs qdbus, and only one of the two runs in a call.
6. Style. `error_dialog()` sits with the file's other small dialog functions, each with one caller (`set_qdbus()`,
   `progress_kdialog()`, `progress_zenity()`). bash, as the file is. CI's shellcheck line is clean.
7. Tests. The repository has no test for this script; the behaviour is shown live with Thunar (FACTS.md).

## The one thing I would weigh again if a maintainer asks

The checker's stderr is captured together with its stdout, and on success that capture becomes the size. The comment
above the call says what this relies on: with `--machine` the checker prints only the size, or only an error. That
holds for the checker's own code (both `warnx()` calls are behind `!machine`, every other writer exits 1).

It doesn't hold for a line that something else writes to the checker's stderr. With stub tools in a container
(stub-stray-stderr.txt) such a line ends the copy with an arithmetic error on this commit, and main still copies. I
did not reproduce it on an installed package, and no Qubes code writes there, so I keep the tree and record it as a
limit.

Keeping the streams apart needs a second run of the checker, a temporary file whose cleanup must share the EXIT trap
of the move name, or a process substitution. Each is more code than the bug needs. They are described in
TRACKER-NOTES.md.

## What I checked on this tree

- `./run-tests` (35 tests) and CI's shellcheck line (113 files, this script among them) in a Fedora 44 container, on
  main 573c5c05 and on the commit: both pass (ci-logs/main-573c5c05.txt, ci-logs/pr716-8ea20ab1.txt).
- The posted head's tree equals this commit's tree: the PR's diff applied to main gives 236b1bcf.
- `style-check --kind commit-msg`: the old subject failed on length; the new one passes. One warning: the prefix
  `qvm-copy-to-vm.gnome:` is not in the checker's list (15 earlier commits on this file use it).
- `style-check --kind shape`: no failure, no warning. It counts 0 code lines because it doesn't take a `.gnome` file
  for code; `git diff --numstat` gives 18 added and 3 removed.

## Shape review

Council RCALW2B-716, `--kind shape`, on tree 236b1bcf232bdbbb849a5679cb37c14f76980d71. Round 1: one blocking point
(GPT 6.3 Astra: inline `error_dialog()`), rejected with the file's own history as evidence. Round 2 with those
answers: clean. GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 say ship. The code's author is Claude Opus 5.5; the
first two critics are from other model families. Every point of both rounds is answered in their RESPONSES.md.

## Size

`git diff --shortstat` against main: posted head 1 file changed, 18 insertions(+), 3 deletions(-); this commit the
same.
