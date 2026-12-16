# PLAN: answer the pre-judge hold on Whonix/Whonix-Installer#5 (body only)

Author: Claude Opus 5.5 (this lane). Code, commits and tree stay as they are:
tree 0d03a08e0d9037908a6623dad8fa44507b79d72a, head 728f5a2, shape round 3 = ship.

## The hold
The pre-judge cleared the code and every other check, but the fold "this branch, both stand-ins"
quotes the log line

    no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt

The file name carries our internal lane ID "l7b". IDs like that must not appear in a PR text,
folds included.

## Options
1. Delete the line from the fold. The Testing and verification spoiler already says "On this
   branch, no stand-in ran", and the proof page's results table says "no stand-in runs" for this
   case (README, row "branch, VBoxManage.exe and cmd.exe in Downloads"), with the full log linked.
   The two `Execute:` lines left in the fold show the System32 cmd.exe and the default
   VBoxManage.exe path, which is what a reviewer checks.
2. Replace it with an edited version of the line (marker path renamed). Rejected: the fold holds
   verbatim lines only, and an edited log line is not verbatim.
3. Rename the marker file in the stand-in and re-run the Windows test. Rejected: costs a full
   Windows 11 run (hours on the loaded host) for one line that option 1 removes without losing a fact.

Chosen: option 1. The maintainer sees the same evidence; nothing new is claimed.

## Steps
1. Delete that one line from body.md (nothing else changes; title unchanged).
2. Cut-only prose round 2 under item RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body; take its
   cut text, restoring only required facts; answer every point in RESPONSES.md.
3. style-check --kind pr-body --repo Whonix/Whonix-Installer: no FAIL.
4. Update the queue item in place (same tree, bundle and head; new council record entries),
   then SUMMARY.md and STATUS.
