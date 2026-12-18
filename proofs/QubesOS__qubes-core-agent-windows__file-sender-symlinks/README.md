# qubes-core-agent-windows: file-sender.exe follows directory symlinks inside copied folders

The file sender of Qubes Windows Tools follows directory symlinks inside a folder that a Windows qube copies to another qube. So files outside the selected folder are sent along. With a link to the parent folder nothing arrived, and the sender was still running when the test stopped it after 15 seconds. This was checked live and is reported as [QubesOS/qubes-issues#11405](https://github.com/QubesOS/qubes-issues/issues/11405), without a pull request. The issue is open on 18 December 2026. It links this page and the [test packer](../QubesOS__qubes-issues__11405/README.md) its steps use.

No security boundary was crossed in live testing, because `file-receiver.exe` confines incoming symlink targets to `Documents\QubesIncoming\<sender>`.

## Result

The peer qube sends a folder containing a link. The Windows qube copies only its subfolder `fwd` back.

| Link inside `fwd` | Shipped sender | Sender that skips links |
|---|---|---|
| to a sibling folder (`more -> ../other`) | also sends a file of the sibling folder | sends only the selected file |
| to the parent (`up -> ..`) | nothing arrives; still running at 15 s, stopped by the test | sends only the selected file |

The selected folder `fwd` holds `photo.txt`. The sibling folder holds `not-selected.txt`, which the shipped sender sent as `fwd/more/not-selected.txt`. The sender that skips links is a reference `mingw-w64` build.

Raw logs: [`t5-filesender-before-after.log`](t5-filesender-before-after.log) is the live before/after run on Windows 11, with the shipped QWT 4.3.0-1 `file-sender.exe` and with the reference `mingw-w64` build. [`t5b-filesender-regression.log`](t5b-filesender-regression.log) is a live regression run with nested folders and no links.

## What happens

A sending qube transfers an archive that contains symlinks over `qubes.Filecopy`. `file-receiver.exe` creates those symlinks inside `Documents\QubesIncoming\<sender>` and confines their targets to that directory.

Later the Windows user copies one subfolder (`fwd`) to another qube with `file-sender.exe`. `ProcessDirectory()` treats directory symlinks and junctions as ordinary directories and recurses into them:

- A relative symlink to a sibling folder (`fwd/more -> ../other`) copies files from `other/` as regular files, even though only `fwd` was selected.
- A relative symlink to an ancestor (`fwd/up -> ..`) leaves `file-sender.exe` running without completing the transfer.

## Design note (why no PR was opened)

`file-sender.c` carries an unfinished `#if 0` `S_ISLNK` block (`file-sender.c:190, 223-235`) from the Linux `qfile-agent` port.

Skipping reparse name surrogates avoids the loop and the traversal into unselected sibling folders ([`reference-skip-reparse-links.patch`](reference-skip-reparse-links.patch), an 8-line reference diff, tested with a `mingw-w64` build). But it silently omits symlinks or junctions that the user created inside copied folders, with no GUI warning.

The issue asks the QWT maintainer: should `file-sender.exe` serialize relative symlinks as `S_IFLNK` entries, warn or fail on junctions, or skip links?

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-windows-tools-4.3.0-1.fc41` (`qubes-core-agent-windows` `02d51a15`), a Windows 11 26H2 qube and a Fedora 44 peer qube. KSM was off, and the test measures pass or fail, not a timing or memory figure.

<!-- models: QubesOS/qubes-issues#11405 -->
## Models used for each step of QubesOS/qubes-issues#11405

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 (lane EXP-U11) |
| verification | Gemini 4 Carbon (lane EXP-U11-ver, the live Windows 11 run) |
| review | Claude Opus 5.5 (judge JQ11-U11, which filed the issue); held rework RESUBMIT-ISSUES-qi-7 council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; this council: GPT 6.3 Astra (round 1 plan critique, round 2 cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then this lane: role names, the disclosure form, two post-cut edits), with cuts proposed by GPT 6.3 Astra in the council and taken by this lane; title by Claude Opus 5.5 (this lane). Earlier text of the issue: Gemini 4 Carbon and Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (judge JQ11-U11 filed it bug:low with the Minor template); kept bug:low by SEC-KIND-SWEEP-20261214 (model not recorded in its SWEEP.md) |
<!-- /models: QubesOS/qubes-issues#11405 -->

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
