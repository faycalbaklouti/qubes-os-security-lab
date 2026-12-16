# `qubes-core-agent-windows`: `file-sender.exe` follows directory symlinks inside copied folders

Live check on bare-metal Qubes OS 4.3.2 (`qubes-windows-tools-4.3.0-1.fc41`, `qubes-core-agent-windows` `02d51a15`, KSM off) with a Windows 11 26H2 qube and a Fedora 44 peer qube.

When a sending qube transfers an archive containing symlinks over `qubes.Filecopy`, `file-receiver.exe` creates those symlinks inside `Documents\QubesIncoming\<sender>` (confining targets to that directory). If the Windows user later copies one subfolder (`fwd`) to another qube using `file-sender.exe`, `ProcessDirectory()` treats directory symlinks and junctions as ordinary directories and recurses into them:

- A relative symlink to a sibling folder (`fwd/more -> ../other`) copies files from `other/` as regular files even though only `fwd` was selected.
- A relative symlink to an ancestor (`fwd/up -> ..`) recurses until the path hits length limits and leaves `file-sender.exe` running without completing the transfer.

No security boundary was crossed in live testing because `file-receiver.exe` confines incoming symlink targets to `Documents\QubesIncoming\<sender>`.

## Design note (why no PR was opened)

`file-sender.c` carries an unfinished `#if 0` `S_ISLNK` block (`file-sender.c:190, 223-235`) from the Linux `qfile-agent` port. Simply skipping reparse name surrogates (`reference-skip-reparse-links.patch`, tested with a `mingw-w64` build in `t5-filesender-before-after.log`) avoids the loop and unselected sibling traversal, but silently omits user-created symlinks or junctions inside copied folders with no GUI warning. Whether `file-sender.exe` should serialize relative symlinks as `S_IFLNK` entries, warn/fail on junctions, or skip links is left to the QWT maintainer as an issue rather than a PR.

## Files

- `t5-filesender-before-after.log`: live before/after run on Windows 11 with shipped QWT 4.3.0-1 `file-sender.exe` vs the reference `mingw-w64` build.
- `t5b-filesender-regression.log`: live link-free nested-folder regression run.
- `reference-skip-reparse-links.patch`: 8-line reference diff skipping name-surrogate reparse points during directory walks.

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
