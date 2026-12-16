# Council FINDINGS-FUZZ-R2-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 74 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-FUZZ-R2-A2/round-3/cut-docs-pages.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Three campaigns on 13 December 2026 fed about 880 million inputs to code that handles data from other qubes." WITH "Three campaigns fed about 880 million inputs to code that handles data from other qubes."
- REPLACE "Every other report of the three campaigns was a bug already in this tracker, a harness artifact or a slow input." WITH "All other reports were known tracker bugs, harness artifacts or slow inputs."
- DELETE "The "Evidence" column says which."
- DELETE "Both are in the log."
- REPLACE "A reader can re-run them from the published files" WITH "Readers can rerun them from the published files"
- REPLACE "The campaigns themselves can be restarted from the published harness scripts" WITH "The published harness scripts can restart the campaigns"
- REPLACE "A qrexec client hangs when these events happen in order:" WITH "A qrexec client hangs when:"
- REPLACE "the second `close_stdin()` in the cleanup at the end of the function is harmless" WITH "the second `close_stdin()` during cleanup is harmless"
- REPLACE "The qube-side `.log` files are transcriptions of the printed run output, because their copy out of the lab failed before the lab was destroyed." WITH "The qube-side `.log` files transcribe console output because copying the logs failed before the lab was destroyed."
- DELETE "The lab was a nested system with KSM on at the host."
- DELETE ": what ran and what it found"
- REPLACE "the work on the qubesdb harness showed that the upstream fuzzer never reaches the parser" WITH "the upstream qubesdb fuzzer never reaches the parser"
- REPLACE "The campaign and coverage tables as the lane's script produced them:" WITH "Script-generated campaign and coverage tables:"
- REPLACE "The parser functions themselves:" WITH "Parser coverage:"
- REPLACE "the harness has looked like this since it was added in" WITH "the bug dates to the harness's introduction in"
- REPLACE "The same unchecked call in the handler for configure messages from the daemon logs stack garbage as the window's previous geometry when verbose logging is on." WITH "With verbose logging, the same unchecked call logs stack garbage as the window's previous geometry on configure messages from the daemon."
- REPLACE "The export tool added a `Co-authored-by` trailer that anyone taking the patches should drop." WITH "Drop the `Co-authored-by` trailer added by the export tool."
- REPLACE "Whether KSM was on at the host wasn't recorded." WITH "The host's KSM status wasn't recorded."
- REPLACE "No qube or real vchan was involved. The vchan was replaced by the harness." WITH "No qube was involved; the harness replaced the vchan."
- DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window."
- REPLACE "with a 4-line fix that moves the read and the check ahead of the allocation." WITH "with a 4-line fix."
- DELETE "The dialog was answered by the harness, not by a person."
- DELETE "The shipped 4.3.20 binary carries the assertion."
- REPLACE "The fixes were tested by the audit alone." WITH "Only the audit tested the fixes."
- REPLACE "The IDE emulation got only 3.6 to 23 minutes of fuzzing per build, because the hang ended every IDE job early, so its coverage is thin." WITH "The hang cut every IDE job short, limiting coverage to 3.6 to 23 minutes of fuzzing per build."
- REPLACE "The single-patch builds were made on master." WITH "Single-patch builds used master."
- DELETE "With both patches the stalled transfer completes, and after the reset QEMU answers again."
- REPLACE "The fuzzing campaign of 13 December hit it twice in the `ehci-tablet` target, once on the R4.3 build with the tracker's fixes and once on the `main` build." WITH "On 13 December, `ehci-tablet` hit the assertion once on R4.3 with the tracker's fixes and once on `main`."
- DELETE "Every run used a QEMU built with AddressSanitizer and UBSan."
- REPLACE "To show that the fix rejects only the bad PIDs, the same cases ran again" WITH "The same cases ran again"
- DELETE "Master still aborts."

### Reader

1. **What is this about?**

   Three fuzzing campaigns tested how Qubes OS components handle data from other qubes. The report documents seven findings from about 880 million inputs, explains why none demonstrated a security impact, and links the evidence and proposed fixes.

2. **What goes wrong today, and for whom?**

   - HVM qubes can crash or hang their own QEMU device model through USB or IDE operations.
   - Users running qrexec commands in dom0 or another qube can be left with a stuck client after the output reader and remote qube disappear.
   - The upstream qubesdb fuzzer never exercises the parser it is supposed to test.
   - A qube can crash or repeatedly reposition windows through its own GUI daemon. Its GUI agent can send uninitialized bytes, and the daemon leaks 88 bytes each time a dom0 user ignores an invalid window request.

3. **What does the change do?**

   It adds an audit report and supporting proof pages covering the findings, proposed fixes, test results, corrections to earlier claims and gaps in coverage. It doesn't change the installed software. One related IDE abort remains unresolved.

4. **Why this approach?**

   The findings stay in the tracker because none demonstrated a security impact and no user has reported them. The separate proof pages let readers inspect individual results without having to reconstruct the entire campaign.

5. **What would you check or ask before merging?**

   - Does every proof link resolve, and do the published files support the reproduction claims despite the missing corpora and binary artifacts?
   - The introduction says every number was checked against raw logs, but some logs were lost or transcribed. Which figures could only be checked against secondary records?
   - Why does the F5 proof say all runs used real `xfwm4` when its artifact table identifies runs using the window-manager model?
   - Does the F3 reproducer actually display the promised exit status? The `echo` writes into the same pipe whose reader has already exited.
   - Can the claims about what a qube “can't” do be limited to what the campaigns observed? Passing the checks doesn't establish that those outcomes are impossible.

6. **Quote each sentence you skimmed or would have skipped.**

   - “The verification pass spot-checked four claims of this review and corrected one line range.”
   - “The rest stands as the campaign pass wrote it.”
   - “This matching wasn't re-checked by the verification pass.”
   - “The campaign's own patch adds the same guard plus a type check and a cleanup of the stale property, and passes the three hand-made cases and the seed suite.”
   - “The export tool added a `Co-authored-by` trailer that anyone taking the patches should drop.”
   - “Drop the `Co-authored-by` trailer added by the export tool.”
   - “The audit alone wrote and tested the fix.”
   - “No independent review.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

   I skimmed the last four on subsequent occurrences. The limitations and disclosure matter, but I had already read them.

7. **Would you open “Testing and verification”? Why or why not?**

   Yes, but there is no section with that title in the supplied text. I'd open the linked proof pages, particularly F3 for the live results and F5 for the distinction between the two patches. The evidence determines how much confidence I can place in the findings.
