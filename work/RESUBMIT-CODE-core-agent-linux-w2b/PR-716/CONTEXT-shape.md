# Context for the shape review: QubesOS/qubes-core-agent-linux#716, final tree

The artifact is `0001-qvm-copy-to-vm.gnome-show-qubes-fs-tree-check-errors.patch`: the one commit (8ea20ab1) that
would replace the PR's single commit (ea469216). It sits on main 573c5c05. Its tree is
236b1bcf232bdbbb849a5679cb37c14f76980d71, the same tree as the posted PR head. Only the commit subject differs: it
was 65 characters, above this repository's 63, and is now 53. This is the tree that would ship.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr716 (commit 8ea20ab1). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched file in full: qubes-rpc/qvm-copy-to-vm.gnome (108 lines with the change). The new function is at lines
  68-74 and the changed block at lines 77-91. The file is installed under four names (qubes-rpc/Makefile lines
  57-61): qvm-copy-to-vm.gnome, qvm-move-to-vm.gnome, qvm-copy-to-vm.kde, qvm-move-to-vm.kde.
- The checker it calls: qubes-rpc/qubes-fs-tree-check.c. With `--machine` it prints the total size on stdout at the
  end (line 305) and returns 0 or 2; every failure goes through `err()`/`errx()` (stderr, exit status 1) before
  that; the "not safe for display" warnings are not printed in machine mode (lines 102-112).
- Dialogs elsewhere in the repository: qubes-rpc/gui-fatal.c (the C tools' `gui_fatal()`: zenity, else kdialog,
  when PROGRESS_TYPE=gui; qfile-agent uses it later in the same copy), qubes-rpc/qvm-open-in-vm lines 94-97
  (zenity, else kdialog), and this script's own choice for the progress bar at lines 102-104 (kdialog for the .kde
  name when kdialog and qdbus exist, else zenity, else none).
- The command-line sibling with the same check: qubes-rpc/qvm-copy lines 100-108.

## The problem (user-reported: QubesOS/qubes-issues#10621)

"Copy to other qube" or "Move to other qube" started from a file manager runs this script. When
qubes-fs-tree-check refuses a file, for example a symlink to /dev/null, the script exits before dom0 is asked for
a target, and the error goes only to stderr, which nobody sees there. The issue asks: "The error `Refusing to copy
unsafe symbolic link "foo"` should be shown in a message box."

## What the diff contains, in full

In qubes-rpc/qvm-copy-to-vm.gnome: a function `error_dialog()` (kdialog for the .kde name when kdialog exists, else
zenity when it exists), and in the block that runs qubes-fs-tree-check: stderr is captured together with stdout,
and when the status is neither 0 nor 2 the message is printed to stderr and shown with `error_dialog` before the
script exits with the same status. `git diff --shortstat` against main: 1 file changed, 18 insertions(+),
3 deletions(-), for the posted head and for this commit alike.

## Results on this tree

- CI's test job commands in a Fedora 44 container (`./run-tests`, then CI's shellcheck line, which covers this
  script): 35 tests pass and shellcheck is clean over 113 files, on main and on this commit
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/ci-logs/). The repository has no unit test for this script.
- Live, nested Qubes OS 4.3.2 with a real Xfce session and Thunar, RPMs built from release4.3 plus this change
  (the script is identical on v4.3.48, release4.3 and main). Right-click on a symlink to /dev/null, "Copy to other
  qube": with the released 4.3.48 nothing appears; with the change a dialog shows the checker's message; exit
  status 1 and no qrexec call in both. Also run with the change: the move name, the .kde name with and without
  kdialog, debian-13-xfce (script copied over the packaged one), a normal copy through the dom0 prompt, a move, a
  file name with a tab (status 2, the `+allow-all-names` path) and a directory with a relative symlink.
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md

## Mechanical gate (style-check --kind shape, on this tree)

No failure and no warning. The checker counts 0 changed code lines because it doesn't take the `.gnome` file name
for code; `git diff --numstat` gives 18 added and 3 removed lines.

## Who wrote it

Claude Opus 5.5 wrote the change on 12 Dec. Claude Fable 5.2 reviewed it as code author on 14 Dec and proposes to
keep it unchanged.
