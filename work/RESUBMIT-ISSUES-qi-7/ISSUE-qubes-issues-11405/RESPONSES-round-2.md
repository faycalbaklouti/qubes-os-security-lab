# RESPONSES, round 2 (author Claude Opus 5.5, 15 Dec 2026)

Round 2: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 4; Gemini 4 Carbon timed out after 900 s and isn't counted). Both critics found the same main fault: the steps told the reader to use `qvm-copy`, which refuses both links, while the test sent the tree with its own packer. The steps now give the commands that ran.

What I checked for this round: the T5 driver script of the 12 Dec run (tracker 28c8ea2c, `work/EXP-U11/finding-02/poc/t5.sh`) sends the tree with `qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py <entries>`, deletes both incoming folders before each run, runs `qrexec-client-vm.exe <linux-qube>|qubes.Filecopy|user|file-sender.exe <incoming>\fwd` in the Windows qube, waits 15 s and lists the Linux incoming folder. `pack.py` in proof-for-publish/QubesOS__qubes-issues__11405/ is byte for byte the script it used (SHA-256 dec8b63caeb13e6e... for both). The fold equals the published log line for line, apart from the two qube names and the KSM note on line 1, as its summary says. Source lines read at R4.3.0 (f79d290a; `main` 02d51a15 has no change in these files): file-sender.c 189-190 (`FIXME: symlink`), 224-235 (`#if 0` symlink branch), 271-277 (attribute read and the directory test), 321 (recursion); unpack.c 273-282 (canonicalize, prefix check), 367 and 373 (link target sanitized, directory flag only when the target exists).

## GPT 6.3 Astra

B1. Steps 1 and 4 use `qvm-copy`, which rejects both links. Fixed: step 1 gives the packer command that ran, says that `qvm-copy` refuses this link, and links the packer (published by the judge with the proof folder; the URL carries TRACKER_SHA). The packer writes entries in the order given, so `other` exists before the link is unpacked. Step 4 starts with "Delete both incoming folders", as the script did.

B2. Summary overstates: links inside the folder, and "doesn't finish". Fixed: "Copying a folder from a Windows qube to another qube also copies files from outside that folder if a directory symlink inside it points there. With a link to the parent folder, the sender was still running after 15 seconds in my test, and nothing had arrived."

B3. The receiver sentence claims provenance. Fixed: the run's fact comes first ("the Linux qube that received `not-selected.txt` had supplied both that file and the link"), and the path check is its own sentence with its permalink.

B4. No fold; the test-build result lacks its output. Fixed: the whole test log is in one fold, and the text says that the test build's parent run ended with `vchan connection closed early` instead of a clean exit.

N1. Keep release, title and one problem. Agreed; no change.
N2. "My test sent the tree from a script ...". Fixed: the note under step 2 says what the test ran instead of the menu, and Additional information says "I ran the steps from a script and didn't test the menu entry."
N3. Expected presumes completion. Not applied: a copy that finishes without outside files is the observable a user expects, and the question in Additional information leaves the design open.
N4. "These are the two runs ...". Fixed: "The test log shows both runs with the installed sender:".
N5. "although the source treats them the same way". Fixed: removed; the text says only "I tested only links that the receiver created."
N6. "Link handling looks unfinished" and "ported from the Linux sender". Partly fixed: "ported from the Linux sender" is removed. "Looks unfinished" stays as a marked inference with its two reasons, the comment and the disabled branch.
N7. Linux sender reference and tags. Fixed: the `pack.c` link covers lines 188-218 (send block and the non-directory return), names qubes-linux-utils v4.3.20, and the tag sentence names R4.3.0 of qubes-core-agent-windows and says `main` has the same code.
N8. "It only logs a warning". Fixed: "That build writes a warning to the log of Qubes Windows Tools and shows nothing to the user." This describes the test diff, which the linked record holds.
N9. Model line. Fixed: GPT 6.3 Astra is in the review list (its plan-round critique of 14 Dec was adopted, and this round's is valid). The checker's S6 warning on the line stays.

CHOICE A. Kept.

## Gemini 4 Neon

B1. Same as GPT B1. Fixed as above. The step names the packer and that `qvm-copy` refuses the link, and the note under step 2 says that the Windows side ran the command of the Send To entry.
B2. Wrong tag for the qubes-linux-utils link, "links" for URLs, and a short `pack.c` range. Fixed: "The Windows permalinks point to the tag R4.3.0 of qubes-core-agent-windows", qubes-linux-utils v4.3.20 named at its link, and `pack.c` lines 188-218.
B3. Test-build claims hide `vchan connection closed early` and the log-only warning. Fixed as at GPT B4 and N8.
B4. GPT 6.3 Astra missing from the review list. Fixed.

N1. "Still running" can't tell recursion from an unanswered error dialog. Fixed: Actual says "I didn't check whether it was waiting on an error dialog."
N2. Widen the `ProcessDirectory()` link to the attribute check. Fixed: lines 271-326, and the sentence says it "checks only the directory attribute, not whether the entry is a reparse point".
N3. Qualify the receiver's confinement as the default incoming folder. Not applied: the sentence already says "the incoming folder of the sending qube", which is the default `qubes.Filecopy` folder that the run used.
N4. Unqualified "links" next to junctions. Fixed with GPT N5: the junction clause is gone.
N5. Windows 11 "Show more options". Fixed: step 2 says the entry is under "Show more options" on Windows 11.
N6. "Folder" three times in the summary. Fixed by the new first sentence.
N7. Repeated "from a script" in the step note. Fixed: one sentence names the command the test ran instead of the menu.
N8. W7 "These" and which subset of a multi-build log is shown. Fixed: "The test log shows both runs with the installed sender:", and the fold summary names all three builds.
N9. 35-word receiver sentence. Fixed: two sentences (B3).
N10. Component names and length. Partly fixed: "the Windows sender", "the receiver" and "the Windows tools" each name one program; the visible text keeps the steps a maintainer can run and the one design question.

CHOICE A. Kept.

## Gemini 4 Carbon

Timed out after 900 s, no critique. Not named in the review list for this round.
