# RESPONSES, round 1 (author Claude Opus 5.5, 15 Dec 2026)

Round 1: blocking (Gemini 4 Neon 4 blocking, 7 non-blocking; Claude Opus 5.5 1 blocking, 11 non-blocking; GPT 6.3 Astra and Gemini 4 Carbon failed). The round 1 body and plan were by Claude Fable 5.2; this revision is by Claude Opus 5.5. Every point is answered below. New code evidence is in EVIDENCE-round-2.txt (qubes-core-agent-windows at 02d51a15, which is origin/main).

## Gemini 4 Neon

B1. Step 2's command can't be pasted: `|` is a pipe in cmd.exe and PowerShell, the path is wrong, and the user name is hard-coded. Fixed. Step 2 now uses the menu entry the installer creates: "right-click `fwd` in that folder, choose "Send to" and then "Copy to other qube", and pick a Linux qube" (qubes-installer-qubes-os-windows-tools, vs2022/installer/CoreComponents.wxs lines 248-253: a Send To shortcut on qrexec-client-vm.exe with the argument `@default|qubes.Filecopy|%USERNAME%|[RPC_HANDLERS_DIR]\file-sender.exe`; Package.en-us.wxl line 15: "Copy to other qube"). The difference to the test is stated once under the steps: "My test sent the tree from a script and ran the installed `file-sender.exe` from a script instead of the menu. The test used the Linux qube that sent the tree as the destination." No command line is claimed that the log doesn't show.

B2. "from outside it" can bind to the Windows qube. Fixed: "Copying a folder from a Windows qube also copies files from outside the folder when the folder contains a directory symlink."

B3. The excerpt splices two parts of the log without a mark, and the harness format isn't explained. Fixed: two blocks, each one contiguous part of t5-filesender-before-after.log (the runs with the installed sender), introduced by "These are the two runs with the installed sender, from the log of the test script, which prints what the Linux qube sent and then what it received:". The note under the steps says the Linux qube was also the destination. PLAN.md no longer says nothing was cut.

B4. "send relative symlinks as Linux does" is wrong. Fixed: the Linux sender sends any symlink as a symlink entry with its target as read (qubes-linux-utils v4.3.20, qrexec-lib/pack.c lines 188-191), and the text now says "The Linux sender sends a symlink as a symlink instead of following it", with that permalink. The question is "Should the Windows sender skip these links, send them as links like the Linux sender, or stop with an error?", with no claim about relative targets.

N1. Tense and the repeated timing in Brief summary. Fixed: the summary says "With a link to the parent folder, the copy doesn't finish." The 15 seconds are only in Actual, in the past tense.

N2. "It sends it as a symlink." Fixed as in B4, one sentence.

N3. "sender" means the Linux qube in paragraph 1 and file-sender.exe in paragraph 2 (W9). Fixed: "inside the incoming folder of the qube that sent them", and paragraph 2 starts "The Windows sender walks the selected folder".

N4. Heavy subject and two sentences on one untested item. Fixed: "I tested only links that the receiver created, not junctions or links that a user makes outside `QubesIncoming`, although the source treats them the same way." The last clause is marked as read from the source.

N5. Redundant opener, the passive, and what the test build does. Fixed: "A test build that skips them delivered only `photo.txt` in both cases. It only logs a warning about each skipped link." (reference-skip-reparse-links.patch line 35, `LogWarning("skipping link ...")`). The text claims nothing about how the patched sender ended; the log's patched run with the parent link ends with a "vchan connection closed early" line from qrexec-client, which is in the linked log.

N6. Pin to the release tag. Fixed: the repository has the tag R4.3.0 (f79d290), and file-sender.c, file-receiver.c and unpack.c are the same there as at 02d51a15 (git diff --quiet, 15 Dec). All three Windows permalinks now use f79d290, and the text says "The links point to the tag R4.3.0, and `main` has the same code."

N7. "I tested on bare metal." adds nothing for a userspace bug, and the link was a fragment. Fixed: the sentence is gone, and the link is inside "The logs and the test diff are in the test record."

N8. CONTEXT-ALL.md rule 1 and partial logs. Fixed in rule 2: when a block or fold keeps only some sections of a multi-build log, the sentence before it says so.

CHOICE: A. Kept.

## Claude Opus 5.5

B1. The receiver's confinement of link targets is stated without evidence, and it is the reason for `bug`. Fixed with the code. file-receiver.c builds incomingDir as `QubesIncoming\<QREXEC_REMOTE_DOMAIN>` (lines 66-110); SanitizePath() in unpack.c refuses a link target that isn't relative (lines 223-227), joins it to the link's folder, canonicalizes it, and refuses it unless it starts with incomingDir (lines 281-286). The text now says "because the receiver keeps the targets of received links inside the incoming folder of their sender", with a permalink to unpack.c lines 281-286. The tag stays `bug`: the extra file in the copy is one that the same Linux qube had sent.

N1. Summary sentence 2 repeats the cause. Fixed: removed from the summary.

N2. The pointer goes to the signature, not the loop; the disabled branch isn't used. Fixed: "[the loop in `ProcessDirectory()`](...#L296-L326) never checks for a reparse point", and "the file has a `FIXME: symlink` comment and a disabled symlink branch ported from the Linux sender ([lines 189 to 235](...))" (line 190 is the FIXME, lines 224-235 the `#if 0` `S_ISLNK` block).

N3. No release tag in this repository. Corrected: the repository does have the tag R4.3.0 (f79d290; it isn't v-prefixed, so the earlier tag list missed it), and file-sender.c, file-receiver.c and unpack.c there equal 02d51a15. The permalinks now use f79d290, and the text says "The links point to the tag R4.3.0, and `main` has the same code." (CONTEXT-ALL.md rule 5).

N4. The Linux sender sentence has no source and two "it"s. Fixed as Neon B4.

N5. The Actual block is long and repeats the steps. Partly fixed: two blocks, each a whole contiguous part of the log (Neon B3). Kept the "first sent" and "then copies" lines: they show which qube sent what, which the format note relies on.

N6. Tense. Fixed: past tense for the run in Actual, present tense for behaviour in Brief summary.

N7. "the command behind the Send To entry". Fixed: the step uses the menu, and the note says the test ran the installed sender from a script (Neon B1).

N8. Heavy subject and "elsewhere". Fixed: "I tested only links that the receiver created, not junctions or links that a user makes outside `QubesIncoming`, which go through the same code."

N9. "doesn't tell the user" from the diff, not from the run. Fixed: "That build doesn't tell the user that it skipped a link." (it describes the build, whose diff has no warning).

N10. Step 1 commands and list indentation. Fixed: the fences inside steps are indented by three spaces, and step 1 names `ln -s ../other fwd/more` and `qvm-copy`. I kept the tree, since the test sent it from a script, not with these commands. Step 4 says `other` isn't needed.

N11. The final link is a fragment. Fixed.

N12. Put the 8-line skip diff inline. Rejected: the issue asks the maintainer which behaviour to choose, and an inline diff would preempt the answer; the linked test record has it.

CHOICE: A. Kept.

## GPT 6.3 Astra, Gemini 4 Carbon
Failed after 8 s and 14 s, no critique. The review list names Claude Opus 5.5 (the earlier review in attribution.json and this round) and Gemini 4 Neon, not GPT 6.3 Astra, which the round 1 draft had named.
