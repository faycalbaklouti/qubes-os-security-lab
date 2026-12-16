# RESPONSES, round 4 (author Claude Opus 5.5, 15 Dec 2026)

Round 4: blocking (3 valid critiques; GPT 6.3 Astra 2 blocking points, Gemini 4 Neon 3, Gemini 4 Carbon 1). Every change since round 4 is in ISSUE-qubes-issues-11405/body-round-4.diff; the proof folder's pack.py and README.md changed too (Carbon N7). The sources of the new sentences are in EVIDENCE-round-5.txt. Four rounds are done, so round 5 is the arbiter round; the two points where critics disagree are put to it.

## GPT 6.3 Astra

B1. The causal claims about the early shutdown in paragraph 3 and in the fold lead-in go past the record. Fixed in the visible text with the critic's sense: "The log has no process status for the run of that build with the parent link, so I don't know whether the sender exited in that run." In the fold the shutdown is said as the lane notes record it, and the cause of the `vchan` line is marked as an inference: "I shut the Linux test qube down too early, while the test script was still running. The process check after each run sends its script to the Windows qube from the Linux qube. So I think the shutdown caused the `vchan connection closed early` line after the patched run with the parent link. The shutdown also cut off the last case, a folder without links." (EVIDENCE-round-4.txt section 5: the notes of 16:04:16Z and 16:05:07Z, and `wps` in lib.sh). Neon B3 asks for more cause in both places, so this point goes to the arbiters.

B2. "Then repeat steps 1 to 3" fails: the second tree has `fwd/up`, not `fwd/more`, and the `cd` of step 3 leaves the shell outside the folder with `pack.py`. Fixed. Step 3 lists in a subshell, `(cd ~/QubesIncoming/<windows-qube> && find . -mindepth 1 | sort)`, as the driver did in a separate command, so the shell stays where it was. Step 4 reads "Empty the two incoming folders again. Then, in the folder with `pack.py`, repeat steps 1 to 3 with a link to the parent folder. Check for `fwd/up` instead of `fwd/more`, and send this tree in step 1:".

N1. The summary put a `When` clause first and "the copy stalled" read more into a bounded observation. Fixed: "The Windows file sender follows directory symlinks when it copies a folder to another qube, so the copy can include files from outside that folder. In my test with a link to the parent folder, nothing had arrived after 15 seconds, and the sender was still running." The error-dialog caveat stays in Actual.

N2. The nine-word subject of the preamble and "It does that only if". Fixed: "Start with empty incoming folders for this pair: `~/QubesIncoming/<windows-qube>` in the Linux qube and `Documents\QubesIncoming\<linux-qube>` in the Windows qube." and "The receiver sets the directory flag on a link only if its target is already a directory".

N3. Step 2: lead with the tested command, "returns at once" says more than the code, and step 3 queried the process list twice. Fixed. Step 2 now opens with the tested command and its two assumptions (the account `user`, a profile path without spaces), says "The client returns without waiting for the copy to finish.", and gives the menu entry as the untested alternative. Step 3 runs one query, `$p = Get-Process file-sender* -ErrorAction SilentlyContinue`, and stops the processes it found, as the driver did.

N4. Trim the two visible excerpts to the decisive lines with omission marks. Not applied. The blocks are 8 and 4 lines; their "first sent" lines show the tree a reader compares with the received list, and omission marks would make two short blocks harder to read. The fold keeps the whole log. This point goes to the arbiters as well.

N5. "its canonical target is inside" can read as a guarantee about the resolved target. Fixed: "the receiver creates a link only if the canonical path of its target starts with the incoming folder of the sending qube". That is the `PathIsPrefix` check on the canonicalized path in unpack.c lines 272-286 (EVIDENCE-round-5.txt section 5).

N6. "send them as links like the Linux sender" contradicts step 1, where `qvm-copy` refuses these links. Fixed: "Should the Windows sender skip directory links, send links that pass a check like the one in `qvm-copy` as links, or stop with an error?"

N7. "doesn't tell the user" and "copied that folder in full". Fixed: "The test change logs a warning and shows no dialog when it skips a link." (the test patch adds `LogWarning` and `continue`, EVIDENCE-round-5.txt section 2) and "all three builds delivered every expected path and exited" (the separate run lists the five paths and "sender has exited" for all three builds, section 1).

N8. Release line, headings, proof link, the one fold, the model line, TRACKER_SHA. Agreed; no change.

CHOICE A, and the critic's preference for an explicit error. The body asks the maintainer and doesn't choose; the one tested option is reported as tested.

## Gemini 4 Neon

B1. The `pack.c` sentence claimed link checks that those lines don't make. Fixed: "The Linux sender sends a link as a link and doesn't follow it". Lines 188-218 at v4.3.20 show exactly that: `lstat`, `readlink`, a header with the target, and no descent into a link (EVIDENCE-round-5.txt section 3). The check lives in `qubes-fs-tree-check`, which `qvm-copy` runs first (section 4); step 1 already says that `qvm-copy` refuses these links, so I added no second link.

B2. "the copy stalled and nothing arrived". Fixed (see GPT N1).

B3. Only the Linux test qube was stopped, and by the test operator, not by itself; say so in both places and explain the `vchan` line. Applied in the fold: the actor, the one qube and "too early" follow the lane notes, and the path of the process check explains the `vchan` line, marked with "I think" because no log ties the two together. Not applied in the visible paragraph, where GPT B1 asks for no causal claim; it states only the gap and what it means for the reader. This point goes to the arbiters.

N1. Summary: a fronted `When` clause and "folder" three times. Fixed (see GPT N1).

N2. The subject of the preamble. Fixed (see GPT N2).

N3. "It does that only if", and the dom0 prompt only in step 2. Fixed: the noun is repeated, and the preamble now says "Allow each copy when dom0 asks.", which covers steps 1, 2 and 4.

N4. Step 2 put the background sender before the dom0 check. Fixed: "The client returns without waiting for the copy to finish. Once dom0 allows the copy, `file-sender.exe` runs in the background."

N5. The receiver sentence: the prefix check also allows the incoming folder itself, and the per-sender folder comes from file-receiver.c. Fixed in wording: "starts with the incoming folder of the sending qube" covers the folder itself, as for `fwd/up -> ..`. The sentence names the default destination, which is where the sending qube's folder is added (file-receiver.c lines 77-117, EVIDENCE-round-4.txt section 3); the link stays on the check itself.

N6. The fold lead-in: `'s` on a build noun, prose names that don't match the log's `stock` and `patched`, and renames that are already in the published log. Fixed: "The stock and patched builds are mingw-w64 builds of `main` (02d51a1) without and with the test change. Compared with the published log, a test folder is renamed, a test label is removed, and a note on a kernel memory setting is cut from the first line." The fold summary names the two builds the same way. EVIDENCE-round-5.txt section 6 shows that these are the only differences.

CHOICE A. Agreed.

## Gemini 4 Carbon

B1. The `pack.c` sentence. Fixed (see Neon B1).

N1. The decisions to keep. Agreed.

N2. Summary. Fixed (see GPT N1).

N3. The subject of the preamble. Fixed (see GPT N2).

N4. "It does that" and the permalink range. Fixed: the noun is repeated, and the link now covers lines 372 to 377, the flag and `CreateSymbolicLink`.

N5. "its run" in paragraph 3 after two other nouns. Fixed: "for the run of that build with the parent link".

N6. The fold lead-in. Fixed (see Neon N6).

N7. The published `pack.py` names an internal lane in its comment, and the README calls it byte for byte the tracker copy. Fixed: the comment line now starts "# Test packer:", the README says "Only its second line, a comment, differs from the copy in the tracker under `work/` (commit 28c8ea2c).", and its model line says who edited that line. EVIDENCE-round-5.txt section 7 shows the one-line diff; `py_compile` passes. The README's own style check now has no warning (its first paragraph is split and the entry formats are a list).

CHOICE A. Agreed.
