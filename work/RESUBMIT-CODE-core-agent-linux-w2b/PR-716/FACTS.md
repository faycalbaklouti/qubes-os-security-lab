# Facts for the text of QubesOS/qubes-core-agent-linux#716 (code kept, 14 Dec 2026)

For the prose step. Written by Claude Fable 5.2 on 14 Dec 2026 from the final diff (commit `8ea20ab1`, tree
`236b1bcf`), the published proof page and its logs. The thread was read at 21:26 UTC.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets
is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference.

Proof page (already published, covers this exact tree):
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md
File names below are relative to that folder.

## The change as it is now

- Commit `8ea20ab1` on `main` `573c5c05`, tree `236b1bcf232bdbbb849a5679cb37c14f76980d71`. The tree is the one of the PR
  head `ea469216`; only the commit subject differs.
- Diff against `main`: 1 file, 18 insertions, 3 deletions, in `qubes-rpc/qvm-copy-to-vm.gnome`.
- New commit subject: "qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors" (53 characters; the old one had 65).
  **The PR title changes with it**: `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors [bug:mid]`.
- Commit message: `PR-716/commit-msg.txt`. Its first sentence names a program; the body on the PR already opens
  with a sentence that names none.
- Kind and priority stay `bug:mid`: a user-reported functional bug, no security claim.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | "Copy to other qube" or "Move to other qube" from a file manager does nothing visible when `qubes-fs-tree-check` refuses a file, for example a symlink to `/dev/null`. The file is not copied and the user isn't told. | V [S] | QubesOS/qubes-issues#10621; `logs/10621-before.log`, `shots/10621-before-02-after-click.png` |
| 2 | Who: anyone who starts the copy from a file manager. A user reported it. | V [S], a few words | issue #10621 |
| 3 | Cause: the script exits before dom0 is asked for a target, and the checker's message goes only to stderr, which a file manager doesn't show. | V [C] | diff; `logs/10621-before.log` (no qrexec call in dom0's journal) |
| 4 | The change: the message is shown in a zenity dialog, or a kdialog one for the `.kde` entry point, and still printed to stderr. The exit status is unchanged. | V [W] | diff |
| 5 | Why one capture for both streams: with `--machine` the checker prints only the size when it succeeds and only an error when it fails. | V [W], only if a maintainer would ask (the code comment says it) | `qubes-rpc/qubes-fs-tree-check.c` lines 102-112 and 304-307 |
| 6 | The path for file names that are not safe for display (exit status 2, `qubes.Filecopy+allow-all-names`) is unchanged. | V, one clause | `logs/regression.log` |
| 7 | Live result with Thunar on fedora-44-xfce, right-click on `foo` (a symlink to `/dev/null`), "Copy to other qube". Official 4.3.48: nothing on screen, no qrexec call, exit status 1. With the change: a dialog with `qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"`, no qrexec call, exit status 1. | V [T], with the screenshot pair | README table; `shots/10621-before-02-after-click.png`, `shots/10621-after-02-after-click.png` |
| 8 | How it was installed: RPMs built from release4.3 plus the change, installed in a fedora-44-xfce template with dnf. The script is identical on v4.3.48, release4.3 and main. | V [T], a few words | README "Patch", `logs/builds.log`, `logs/install.log` |
| 9 | Other entry points with the change: the move name shows the same dialog and leaves the file in place; the `.kde` name falls back to zenity without kdialog and uses kdialog 26.08.3 when it is installed; debian-13-xfce shows the same zenity dialog. | V [T], one sentence; table F | README "Other entry points", `logs/10621-entrypoints.log` |
| 10 | Still working with the change: a normal copy through the dom0 prompt, a move, a file name with a tab (status 2), a directory with a relative symlink. | V [T], one sentence; table F | README "Regression", `logs/regression.log`, `logs/regression-gui.log` |
| 11 | Repository checks: `./run-tests` 35 tests pass and CI's shellcheck line is clean over 113 files (this script among them), on `main` and on the commit. The repository has no unit test for this script. | F | lane folder `PR-716/ci-logs/`; `logs/shellcheck.log` |
| 12 | Not run: the Dolphin, Nautilus and Caja menus (the scripts they call were run directly), and a .deb build (on Debian the script was copied over the packaged file). | V [L], one sentence | README "Not covered" |
| 13 | A failed check now waits until the dialog is closed before the script exits. Caja calls the script and waits for it; it already waits during a whole copy. | P | `PR-716/round-2-RESPONSES.md` |
| 14 | Limit of the single capture: a line that something other than the checker writes to its stderr during a successful check (a dynamic loader warning, for example) ends the copy with an arithmetic error. Shown with stub tools in a container only; `main` copies in the same setup. No Qubes code writes there. | P; V only if a maintainer asks about `2>&1` | `PR-716/stub-stray-stderr.txt` |
| 15 | `kdialog --error` is used where merged code uses `kdialog --sorry`; a file name with markup in a kdialog box was not tried. | P | `PR-716/round-2-RESPONSES.md` |
| 16 | Test system: nested Qubes OS 4.3.2, KSM on at the outer host. Nothing measured depends on timing or memory. | X in the visible text (D2.5); the release only | README "Environment" |
| 17 | Reference line: `Fixes QubesOS/qubes-issues#10621`, in the commit message and in the PR text. | V [R] | commit message |
| 18 | Proof link: the page above, one link. | V [R] | - |

Visible limit: fact 12 is the one limitation sentence.

## One example (D1.3)

The screenshot pair of fact 7 (D2.7, a GUI change). Both are whole-screen captures, visually checked on 12 Dec:

- Before: `shots/10621-before-02-after-click.png` (Thunar, nothing else on screen after the click).
- After: `shots/10621-after-02-after-click.png` (the error dialog in front of Thunar).

Image URLs take the form
`https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/shots/<file>`.
The body on the PR shows a two-row table and only the "after" picture; with the pair, the table can go into a fold.

## Folds

The body on the PR has two folds (before, after) with the run logs. They are right for this tree. To fix in them: the
qube names `e2e-if2-src` and `e2e-if2-dst` (name them `work` and `target`), the package tag `if2.1fix` in the "after"
fold, and the `host_boot_id=` and `boot_id` lines (D2.5). A third fold for facts 9 and 10 (entry points and regression)
can take the two tables from the README.

## What the body on the PR says that needs to change

Read at 21:26 UTC (`snap/latest/body-716.md`, 8,378 characters). Write the text again from this list (D2.9).

- The title: new subject, see above.
- "Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0)": the release only (D2.5).
- "This shows the error ...": T6, state the behaviour.
- The lab names in the folds, as above.
- The `Models used:` line is missing.

## Model record for the `Models used:` line

| Step | Model | Source of the record |
|---|---|---|
| finding | none: a person reported the problem (QubesOS/qubes-issues#10621) | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR |
| verification | Claude Opus 5.5 (live runs, 12 Dec); Claude Fable 5.2 (repository checks, tree comparison and the stub check, 14 Dec) | same entry; this lane |
| patch | Claude Opus 5.5 (12 Dec). Claude Fable 5.2 reviewed it as code author on 14 Dec and kept it; it only shortened the commit subject. | same entry; this lane |
| review | GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 (shape rounds, 14 Dec). The record names no model for the judge session that opened the PR. | council RCALW2B-716 rounds 1 and 2; same entry, "unknown" |
| text | the model of the prose step. The body now on the PR is by Claude Opus 5.5. | same entry |

Suggested line, with the text step open: `Models used: verification by Claude Opus 5.5 and Claude Fable 5.2, patch by
Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by <model>.`

## State of the thread

Read from the hourly snapshot taken at 21:26 UTC on 14 Dec 2026: open, not a draft, head `ea469216`, base `main`. No
review and no comment by anyone. The issue QubesOS/qubes-issues#10621 is open.
