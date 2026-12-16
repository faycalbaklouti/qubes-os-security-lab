REPLACE "Three campaigns on 13 December 2026 fed about 880 million inputs to code that handles data from other qubes." WITH "Three campaigns fed about 880 million inputs to code that handles data from other qubes." because the title gives the date.
REPLACE "Every other report of the three campaigns was a bug already in this tracker, a harness artifact or a slow input." WITH "All other reports were known tracker bugs, harness artifacts or slow inputs." because the paragraph already identifies the campaigns.
DELETE "The "Evidence" column says which." because the column heading and entries make this clear.
DELETE "Both are in the log." because the preceding sentence already describes the two recorded observations.
REPLACE "A reader can re-run them from the published files" WITH "Readers can rerun them from the published files" because the direct wording is shorter.
REPLACE "The campaigns themselves can be restarted from the published harness scripts" WITH "The published harness scripts can restart the campaigns" because the passive construction adds nothing.
REPLACE "A qrexec client hangs when these events happen in order:" WITH "A qrexec client hangs when:" because the following description already specifies the order.
REPLACE "the second `close_stdin()` in the cleanup at the end of the function is harmless" WITH "the second `close_stdin()` during cleanup is harmless" because the location of the cleanup adds nothing to the explanation.
REPLACE "The qube-side `.log` files are transcriptions of the printed run output, because their copy out of the lab failed before the lab was destroyed." WITH "The qube-side `.log` files transcribe console output because copying the logs failed before the lab was destroyed." because this keeps the provenance and its limitation in fewer words.
DELETE "The lab was a nested system with KSM on at the host." because the Results section already states both facts.
DELETE ": what ran and what it found" because all three campaign titles already name the targets and date.
REPLACE "the work on the qubesdb harness showed that the upstream fuzzer never reaches the parser" WITH "the upstream qubesdb fuzzer never reaches the parser" because the discovery process adds nothing to the finding.
REPLACE "The campaign and coverage tables as the lane's script produced them:" WITH "Script-generated campaign and coverage tables:" because the internal workflow is irrelevant to readers.
REPLACE "The parser functions themselves:" WITH "Parser coverage:" because the following list gives the coverage figures.
REPLACE "the harness has looked like this since it was added in" WITH "the bug dates to the harness's introduction in" because the commit and date already establish the history.
REPLACE "The same unchecked call in the handler for configure messages from the daemon logs stack garbage as the window's previous geometry when verbose logging is on." WITH "With verbose logging, the same unchecked call logs stack garbage as the window's previous geometry on configure messages from the daemon." because this keeps the trigger and effect without describing the handler twice.
REPLACE "The export tool added a `Co-authored-by` trailer that anyone taking the patches should drop." WITH "Drop the `Co-authored-by` trailer added by the export tool." because the instruction and its reason fit in one short sentence.
REPLACE "Whether KSM was on at the host wasn't recorded." WITH "The host's KSM status wasn't recorded." because the shorter wording preserves the uncertainty.
REPLACE "No qube or real vchan was involved. The vchan was replaced by the harness." WITH "No qube was involved; the harness replaced the vchan." because the second sentence already establishes that no real vchan was used.
DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window." because it repeats the title and the next sentence explains the cause.
REPLACE "with a 4-line fix that moves the read and the check ahead of the allocation." WITH "with a 4-line fix." because the Fix section immediately describes the change.
DELETE "The dialog was answered by the harness, not by a person." because the Results section already says the harness answers the dialog.
DELETE "The shipped 4.3.20 binary carries the assertion." because the Versions table and the first sentence of Why it happens both establish this.
REPLACE "The fixes were tested by the audit alone." WITH "Only the audit tested the fixes." because the active wording is shorter.
REPLACE "The IDE emulation got only 3.6 to 23 minutes of fuzzing per build, because the hang ended every IDE job early, so its coverage is thin." WITH "The hang cut every IDE job short, limiting coverage to 3.6 to 23 minutes of fuzzing per build." because this states the cause and coverage limit once.
REPLACE "The single-patch builds were made on master." WITH "Single-patch builds used master." because the shorter wording preserves the build distinction.
DELETE "With both patches the stalled transfer completes, and after the reset QEMU answers again." because the results table already shows both outcomes.
REPLACE "The fuzzing campaign of 13 December hit it twice in the `ehci-tablet` target, once on the R4.3 build with the tracker's fixes and once on the `main` build." WITH "On 13 December, `ehci-tablet` hit the assertion once on R4.3 with the tracker's fixes and once on `main`." because the two counts already give the total.
DELETE "Every run used a QEMU built with AddressSanitizer and UBSan." because Evidence tier and limits identifies the sanitizers and builds.
REPLACE "To show that the fix rejects only the bad PIDs, the same cases ran again" WITH "The same cases ran again" because the following trace results show which PIDs the fix rejects.
DELETE "Master still aborts." because the results table already shows both assertion failures on stock master.
