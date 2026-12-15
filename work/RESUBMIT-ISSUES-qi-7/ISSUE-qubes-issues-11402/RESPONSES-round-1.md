# RESPONSES, round 1 (author Claude Opus 5.5, 15 Dec 2026)

Round 1 (14 Dec 22:19 UTC): incomplete, one valid critique (Gemini 4 Neon, 4 blocking, 7 non-blocking); GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon failed. A restart at 22:20 UTC died with its session and overwrote the critic files of this folder; it is kept as round-1-restart-died-20261214, and this folder was restored from the lab host's copy of the first run. The body and plan of round 1 were by Claude Fable 5.2; this revision is by Claude Opus 5.5. Every point is answered below, and the code claims were checked again on the qubes-core-admin-client clone (EVIDENCE-round-2.txt).

## Gemini 4 Neon

B1. "The restore fails only when the worker exits with an error" is false for 4.3.36. Accepted and fixed. At 4.3.36, `restore_do()` catches the `QubesException` from `_restore_vm_data()`, logs "Error extracting data" and goes on to "-> Done." (EVIDENCE-round-2.txt, v4.3.36 restore_do). On `main`, commit 31cea81c ("Also, do not report success when extracting data failed", PR #520) re-raises it; 31cea81c is not in v4.3.36 or origin/release4.3. The error branch of `cleanup_tar2()` is the same on both (diff in EVIDENCE-round-2.txt: only the terminate order, an assert and one reset differ). New text: "The extraction worker logs the tar failure and still exits with code 0: cleanup_tar2() in 4.3.36, and the same code on `main`. Since QubesOS/qubes-core-admin-client#520, `main` fails a restore whose worker exits with an error, so this exit code is what lets it report success there. 4.3.36 lacks that change, so it also reports success after a failed worker (#10558)." This matches what our comment of 12 Dec 17:43 told ben-grande. CONTEXT-ALL.md rule 5 now asks for that clause whenever `main` differs on a path the text describes.

B2. The `--verify-only` sentence and steps blame the wrong code and mix in a second problem. Accepted. At 4.3.36, `--verify-only` unlinks each decrypted archive instead of queueing it for extraction (restore.py lines 1560-1563) and skips the handlers (lines 1999-2000), so `cleanup_tar2()` never runs on qube archives. The sentence is gone from the visible text. The fold leaves out steps 4 and 5 and says why in one sentence: "`--verify-only` checks and decrypts each archive but doesn't unpack it, so it can't see this failure (#3498, #11383)." Its summary no longer says "two control steps"; it names the one control restore. The proof README says the same.

B3. "Only someone with the backup passphrase can make such an archive, so I see no security impact" is too broad. Accepted. The sentence is gone and the body makes no security claim. Instead: "I made the broken archive by hand. A missing data chunk takes the same path, and removing a chunk from a backup needs no passphrase. Such a restore also logs `unable to extract files` and exits 0, and the restored qube gets an empty private volume", linked to the published record QubesOS__qubes-core-admin-client__545-truncated-chunks at tracker commit aa0b025e (its table: qube private volume, second chunk missing, 4.3.36 rpm exit 0 and "-> Done."; "the restored qube's private volume is empty"; "ERROR: unable to extract files for .../vm24/private.img.000 is logged even by 4.3.36"). The kind stays `bug` (kind sweep of 14 Dec); whether the missing-chunk case changes that is for the kind judges, and SUMMARY.md flags it for them.

B4. Steps stop before the readback, the excerpt's edits are not disclosed, and the last paragraph claims the steps are the logged commands. Accepted. Step 4 is new: "List the firewall rules of the restored qube: `qvm-firewall --raw test-qube-1 list`". The excerpt's lead-in says "An excerpt from my run, with the qube renamed and lines cut at `...`:". The paragraph "I ran this on R4.3.2 in KVM ... The steps are the commands of that run ..." is deleted.

N1. Passive and pronoun in the summary. Fixed: "A backup restore reports success when tar fails on one of the archives inside the backup. The restore prints the tar error, but then it ends with `-> Done.` and exit code 0, so a script that checks the exit code can't tell."

N2. Past-tense run narration in the summary. Fixed: "The restored qube misses what that archive held, for example its firewall rules."

N3. Step 2 light verb and dangling modifier. Fixed: "Run craft545.py to write a copy of the backup, `out/tar-error.bk`, in which the `firewall.xml` archive of the qube isn't a tar file. The script encrypts that archive with the same passphrase:".

N4. Chained clauses and the colon before the permalink. Partly fixed: the first sentence ends at the permalink and the main-branch detail has its own sentences (B1). The colon stays before the link, which names the code that does it, as in the other issue bodies of this lane.

N5. Delete the environment paragraph. Fixed (B4).

N6. `echo y |`, the template reminder line, the reuse of the name in step 7. The note on step 7 is in the fold now ("The script removed the first restored qube before step 7, so the control restore uses the same name."). Rejected: dropping `echo y |` (it is what ran, and the step works with or without it) and dropping the reminder line from the excerpt (it shows the tool treating the restore as done, and cutting it would need one more `...`).

N7. CONTEXT-ALL.md rules. Rule 5 amended as in B1; the others kept.

CHOICE: A, with the fold trimmed to the restore and its control. Kept.
