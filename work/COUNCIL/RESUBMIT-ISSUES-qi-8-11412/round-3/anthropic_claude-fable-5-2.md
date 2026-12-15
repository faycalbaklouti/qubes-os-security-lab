BLOCKING: none

NON-BLOCKING:
- The precondition is not stated as one. The lead reads as if restoring alone gives root; the later qubesctl run is only implied by "qubesctl uses the restored qube" (T7, D4.1 precondition slot). QSBs name the user action in a conditional ([QSB-118](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt): "If `qvm-copy-to-vm` is used to copy a file ..."). Round 1 accepted naming the later run; round 2 deleted it. | Replace sentence 3 with: "qubesctl names its management qube `disp-mgmt-<target>`. If the restored qube has that name, the next qubesctl run for the target uses it instead."
- W1: "the management qube that qubesctl expects" compares a name with a qube and hides the one identifier the reader needs. | Covered by the replacement above.
- W1: "a command line option for untrusted backups" doesn't name the option. | "I tested a restore with `qvm-backup-restore --paranoid-mode`, the command line mode for untrusted backups."
- W9, W8: `work` is also called "a qube outside the backup", "the target" and "the other qube"; `disp-mgmt-work` is also "the restored qube" and "the second qube". "Two throwaway app qubes" is a count nobody needs, and a third qube held the backup file (restore.log). | "In a KVM VM, the restored qube wrote a file as root in a throwaway app qube that was not in the backup." Step 1: "The backup contained only `disp-mgmt-work`."
- T2: step 1 sends the reader to a log with the long original names, but the shortening is disclosed only under Additional information. | Extend the Steps intro: "Here `work` is the target and `disp-mgmt-work` is the restored qube; the linked logs show their longer original names."
- S5, S7: step 2 is a statement, not an action, between two imperatives. W9: "the Salt check" and "the second file check" are new names for the qubesctl run and the `cat`. | Step 2: "In the run below, look at the state before the qubesctl run: `work` is running, `/tmp/root_proof` doesn't exist in it, and `disp-mgmt-work` is halted." Step 3: "Compare the second `cat /tmp/root_proof` with the qubesd and qrexec entries after it."
- W1: "stock run" and "Original stock log" use our harness word. | "the run below" and "original log"; fold summary "Qubes OS 4.3.2, released packages, from logs/arm-stock.log".
- The fold leaves out 7 lines of arm-stock.log (three header lines, `TEST_RESULT`, the closing shutdown and its exit line, `SCRIPT_DONE`); the summary discloses only the name change. I diffed it: the rest is an exact, ordered match after the two substitutions, and no lab name remains. | Add "header and result lines left out" to the summary.
- T3: "[Original stock log](...). I shortened the qube and file names here." is a fragment, and "here" can be read as the linked log. | "The run below is the [original log](...) with qube and file names shortened and the script's header and result lines left out."
- Actual: "with the following output" calls file contents output; "qrexec logged the connection" names neither the logger nor the qrexec term. | "The file then existed in `work` with this first line, and dom0 logged the qrexec call it allowed:"
- "Check the origin of any qube on that list" names nothing to look at. restore.log shows `qvm-tags` listing `restored-from-backup-at-2026-12-13` on the restored qube, but nothing in the record tests that tag as a check. | Name an observable only if the proof README's "Am I affected" section gives one; otherwise keep the sentence.
- restore.log line 17 ("was not tagged with restored-from-backup-* tag") is unexplained in the body and will draw a question from whoever follows step 1. | No body change unless the proof README explains the line; then add one clause to step 1.
- D1.5: the result is stated in the summary, steps 2-3 and Actual. Maintainers want short text ([core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905)); the task fixes the grounds and the fold. | The step rewrites above remove most of the repetition; cut nothing else.
- Trade-off, log check instead of runnable steps: maintainers prefer steps they can run ([#11042](https://github.com/QubesOS/qubes-issues/issues/11042): "document each single step, from creating the qube"). The task fixes the log check, and constraint 3 makes this issue a pointer to qubes-mgmt-salt#50. | Keep; the intro sentence already says it is a log check.
- Trade-off, role names against log fidelity: constraint 7 decides for role names; the reader has to map them. | Solved by the earlier disclosure above.
- Decisions checked, no change wanted:
  - The six headings are kept, with no other heading.
  - The lead has the attacker as subject, in the QSB-118 form.
  - Expected is observable and links its source, which is what [#11414](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602) was missing.
  - Actual has two verbatim lines; both match arm-stock.log.
  - The fix is a link only, with one fold above the trailer.
  - The release line carries the package version.
  - `Models used:` matches attribution.json and the `ok` critics in the round 1 and 2 SUMMARY.md files; Fable's refused round 2 critique is rightly absent.
  - The S6 warning on that line stands, because constraint 6 requires one line.
- Kind and title: the four grounds support `sec`, so there is no point for the kind review. The title-prefix warning is outside this body (constraint 1). | None.

CHOICE: n/a. The body offers no options; the log check in Steps is fixed by the task.

VERDICT: ready after the non-blocking changes
