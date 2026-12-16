# QubesOS/qubes-core-agent-windows#21: decision (lane RESUBMIT-V3-core-agent-windows, 16 Dec 2026)

Decision: **no code revision now; answer omeg's 14 Dec proposal with one design question, then revise after his answer.** Queue item: a `comment` on the PR. No shape round: no tree is to ship until he answers (recorded reason).

## State of the PR (snapshot 2026-12-15T23:51Z; PR updated 14 Dec 21:05 UTC)

- Head `c37142d9`, two commits on `main` `02d51a15` (unchanged): `3705af15` (temporary path separator, `Co-authored-by: sisyphus-dev-ai` trailer) and `c37142d9` (explicit editor), +110 -26 in `vm-file-editor.c`. Both written by Gemini 4 Carbon (RESUBMIT-ATTRIB).
- omeg, 10 Dec 18:30 UTC: temp path fix good; no extension blocklist, no `ShellExecute`, explicit editor, Notepad by default. We pushed that (the current head).
- omeg, 14 Dec 17:14 UTC: new six-point design (approved handler list in the Qubes registry config, built at QWT setup or on the first run, dangerous handlers blocked there, immutable until a QWT update or the user changes it, text editor otherwise, `CreateProcess`, handle launchers that start children and exit). Unanswered for two days: a reply is owed.

## Why not push a revision now

1. The earlier rework of lane RESUBMIT-CODE-core-agent-windows (commits `ecc1f18`, `510fc4d`, `176d2e2`, tree `ce0bf489`, +283 -23, written by Claude Opus 5.5, never pushed) builds the list on the first run. Its live run 3 shows that with UAC on (the Windows default) the service can't create the key: `ApproveSystemHandlers: RegCreateKeyEx failed with error 0x5: Access is denied.`, token `Mandatory Label\Medium Mandatory Level`. So on a default install the list is never stored and every PDF opens in Notepad, which defeats the goal omeg named ("so formats like PDF and DOCX are usable").
2. Its edit round trips failed in the test harness in every run, stock included (runs 2 and 4: typed edits lost, calls killed after 90 s), so the third commit (waiting for a launcher's children) has no successful live result.
3. Its council stopped with blocking points open: round 3 (patch) 6 points, round 4 (shape) GPT `shrink` with 2 points; no RESPONSES.md for either.
4. Where the list is built decides where most of the code goes (vm-file-editor or the installer). omeg offered both places; the UAC cost is new to him. The rules say to raise a design question instead of guessing (AGENTS.md 7e, `qubes-code-quality` C6.3), and to push one considered revision.

## Meanwhile

The current head passes received files to the configured editor (Notepad by default) instead of `ShellExecuteEx("open")`; it was tested live on 12 Dec (tracker proof at `0d5031a4`). Waiting for one answer costs no fix that is already out. The temp-path commit and the trailer are fixed in the revision after his answer, together with the new body.

## Next revision (acceptance criteria, from council round 1)

- Written after omeg's answer, in the place he picks (vm-file-editor, or the installer plus vm-file-editor).
- EWDK build of every commit; the installed component tested in a Windows qube with UAC on (the default) and off.
- Live: an approved document type opens in its handler, a program or script type and an unapproved type open in the text editor, a type registered after the list was built isn't approved, and saved edits come back to the caller after a launcher that starts a child and exits (runs 2 and 4 of the earlier rework don't show this).
- Stock, patched and stock again, plus the normal-use checks of the earlier proof.

- Added from council round 2, reader answer 5: the setup option must say whose handlers elevated setup reads on a machine with several users, and either option must say how a user changes the list after changing a default application. Test the first setup and later opens separately, with UAC on.

## Records

- Plan: `PLAN.md`; council: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-21/`.
- Earlier rework and its evidence: `RESUBMIT-CODE-core-agent-windows/PR-21/`, `COUNCIL/RESUBMIT-CODE-core-agent-windows-21/` (round-3 inputs `context-patch3.md`, run 3).
