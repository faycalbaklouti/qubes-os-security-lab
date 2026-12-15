# RESPONSES, round 3 (author Claude Opus 5.5, 15 Dec 2026)

Round 3: blocking, 3 valid critiques (GPT 6.3 Astra 3 blocking, 11 non-blocking; Gemini 4 Neon 4 blocking, 9 non-blocking; Gemini 4 Carbon 3 blocking, 5 non-blocking). Every point is answered below. EVIDENCE-round-4.txt has the code and records the new sentences rest on (Send To shortcut, qrexec-client-vm, the receiver's destination and link checks, the process-check helper, the lane notes on the early shutdown, the separate regression run, the test change) and the check of the fold against the raw log: 0 differences after the declared substitutions.

## GPT 6.3 Astra

B1. The `vchan connection closed early` line is credited to the test build, but the driver sends the sender's output to /dev/null and the line came after the listing, where the process check runs. Fixed: "A test build that skips them delivered only `photo.txt` in both cases. An early shutdown of the test qubes interrupted the process check of its run with the parent link, so the log doesn't show whether that sender exited." The fold lead-in says where the line comes from: "The test qubes shut down early, during the process check of the test build's run with the parent link, and the `vchan connection closed early` line comes from that check." (lib.sh `wps` runs `qvm-run` through the Linux qube; the lane notes: "the lane shut e2e-u11-snd down while t5.sh was still running"; the regression log: "interrupted by an early shutdown of the test qubes".)

B2. Steps 3 and 4 leave out the starting state, the wait, the recursive listing and the process check, and tell readers to delete whole incoming folders. Fixed. Before step 1: "Replace `<linux-qube>` and `<windows-qube>` with the names of the two qubes. In each qube, the incoming folder for files from the other qube must be empty at the start." Step 3: "Wait 15 seconds. In the Linux qube, list what arrived with `cd ~/QubesIncoming/<windows-qube> && find . -mindepth 1 | sort`. In PowerShell in the Windows qube, check whether the sender still runs with `Get-Process file-sender*`, and stop it with `Get-Process file-sender* | Stop-Process -Force` if it does." (the driver's own commands). Step 4 removes only "the folders that steps 1 and 2 created in the two incoming folders" and gives the whole packer command for the second tree.

B3. Step 2 says only the destination differs from the menu entry, but the command also passes literal `user` where the entry passes `%USERNAME%`, and the entry wasn't tested. Fixed: "I didn't test that menu entry. My test ran this command in `cmd.exe` as the Windows account `user`, whose profile path has no spaces. The entry passes `@default` and the current user name in place of the Linux qube and `user`:" (CoreComponents.wxs line 253: `@default|qubes.Filecopy|%USERNAME%|...\file-sender.exe`). The bracketed names are explained before step 1.

N1. Summary sentence 1: "outside it" can bind to the qube. Fixed: "When you copy a folder from a Windows qube, the sender follows directory symlinks in the folder, so it can copy files from outside the folder."

N2. Keep the packer; say why `other` must come first. Fixed: "The packer writes a `qubes.Filecopy` stream with the entries in the order given, so `other` arrives before the link to it." The checkpoint sentence after the command gives the reason with its lines: "It does that only if the target is already a directory ([unpack.c] lines 372-374)." The `qvm-copy` sentence now says when it refuses: "`qvm-copy` refuses the two links of this test, because they point outside the top-level folder that holds them." (Carbon B3.)

N3. Make the symlink a checkpoint. Fixed: "Check that the receiver created `fwd/more` as a directory symlink under `Documents\QubesIncoming\<linux-qube>`."

N4. Expected. Kept.

N5. The repeated timing sentence in the summary. Fixed: "With a link to the parent folder, the copy stalled and nothing arrived." The 15 seconds stay in Actual.

N6. The receiver's check applies to the default destination. Fixed: "With the default destination, the receiver creates a link only if its canonical target is inside the incoming folder of the sending qube" (file-receiver.c lines 107-117 add the sending qube's folder only when no destination argument is given).

N7. The Linux sender. Fixed: "The Linux sender sends a link that passes its checks as a link and doesn't follow it ([pack.c] in qubes-linux-utils v4.3.20)."

N8. Shorten the `ProcessDirectory()` explanation. Fixed: one sentence, "In R4.3.0 of qubes-core-agent-windows, `ProcessDirectory()` descends into every directory of the selected folder without checking whether it is a reparse point, so it follows directory symlinks." The FIXME sentence stays as the inference it is.

N9. "shows nothing to the user". Fixed: "The build writes a warning to the Qubes Windows Tools log and doesn't tell the user that it skipped a link." (the test change adds only `LogWarning("skipping link ...")` and `continue`.)

N10. Say in the fold that the link-free case was interrupted and run again. Fixed: "So the last case, a folder without links, got no further. It ran again separately, and all three builds copied that folder in full." with a permalink to t5b-filesender-regression.log.

N11. Title, release, template, disclosure. Kept; the title is fixed by the brief, and its warning and the model line's S6 warning are answered in the lane note.

## Gemini 4 Neon

B1. The `vchan` line misattributed to the test build. Fixed, see GPT B1.

B2. Literal `user`, the unquoted path, and the differences from the menu entry. Fixed for `user` and the differences, see GPT B3. The command stays as it ran: it is the one the log comes from, and a quoted path wasn't tested. Instead the sentence says the test account's profile path has no spaces, so a reader with a space in that path knows to adapt it.

B3. The cut-off link-free case at the end of the fold. Fixed, see GPT N10. The log stays whole; the lead-in explains its end.

B4. Internal names in the fold (`T5`, `u11`). Fixed: the test label is removed from line 1 and `C:\Users\Public\u11\` is `C:\Users\Public\test\` in both lines; the lead-in says so: "In the log the qubes and a test folder are renamed, a test label is removed, and a note on a kernel memory setting is cut from the first line."

N1. Summary pronoun. Fixed, see GPT N1.

N2. Summary sentence 2 repeats Actual. Fixed, see GPT N5.

N3. The test build's UI. Fixed, see GPT N9.

N4. "The Windows tools" and "the receiver". Fixed: "the receiver" in both places.

N5. Saving `pack.py`. Fixed: "In the Linux qube, save [the test packer] as `pack.py` and send this tree to the Windows qube with it."

N6. The untested menu entry said twice. Fixed: said once, in step 2; the sentence in Additional information is gone, and the record link stays.

N7. The `unpack.c` link should start at the canonicalization. Fixed: lines 272-286.

N8. The fold summary and the two unmodified builds. Fixed: the summary is short and has no parenthesis; the lead-in says "The two builds are mingw-w64 builds of `main` (02d51a1) without and with the test change." (driver header: "mingw-w64 test builds of qubes-core-agent-windows main (02d51a1) without / with the patch").

N9. The model line's S6 warning. Kept as one line, with the reason in the lane note.

## Gemini 4 Carbon

B1. The `vchan` claim and the cut-off case. Fixed, see GPT B1 and GPT N10.

B2. Literal `user`, the unquoted path, the early return of `qrexec-client-vm.exe`, and saving `pack.py`. Fixed, see GPT B3, Neon B2 and Neon N5. Step 2 now says "The command returns at once, and `file-sender.exe` runs on in the background. If dom0 asks whether to allow the copy, allow it." (qrexec-client-vm.c lines 89-116 write the request to the agent pipe and return.) Step 3 checks the sender process after the wait. The sentence on dom0 makes no claim about the policy of the test qubes, which the record names but doesn't quote.

B3. "`qvm-copy` refuses this link, because it points outside the copied folder `fwd`" doesn't fit a tree of two top-level folders. Fixed: "`qvm-copy` refuses the two links of this test, because they point outside the top-level folder that holds them." The ordering reason is now its own sentence, see GPT N2.

N1. Summary pronoun and repetition. Fixed, see GPT N1 and N5.

N2. The UI statement. Fixed, see GPT N9.

N3. The repeated caveat, the mingw-w64 builds, the fold summary. Fixed, see Neon N6 and N8.

N4. The separate sentence on the R4.3.0 permalinks. Fixed: the tag is named where `ProcessDirectory()` is cited ("In R4.3.0 of qubes-core-agent-windows, ..."), followed by "`main` has the same code."

N5. Decisions that match maintainer norms. Kept.

## Choice

All three critics chose A. A stays.
