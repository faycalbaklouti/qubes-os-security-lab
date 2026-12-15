# Responses to council round 2 (patch, issue and PR text), EXP-U36-01-FABLE

Author of the texts: Claude Opus 5.5 (writer gate moved this lane from Fable 5.2 to Opus 5.5 at 10:19Z, 15 Dec). Patch and test: Claude Fable 5.2; the commit message is now revised by Opus 5.5 too, with the tree unchanged.

Critics: GPT 6.3 Astra, Gemini 4 Neon, and a third slot booked as Claude Fable 5.2 that ran on Claude Opus 5.5 after its fallbacks failed (SUMMARY.md, "actual: claude-opus-5-5"). That third critique is the same model as the text author, so I treat it as a self-check; the independent critiques are GPT and Gemini (two other families). All three chose option A and `[sec:low]`, and none found a functional defect in the patch.

Outcomes: fixed (with the change made), or rejected (with the reason and its evidence). Nothing was out of scope. `git diff --shortstat fb2b66d8` before and after the round: 3 files changed, 39 insertions(+), 6 deletions(-) both times. The tree stays 38f107f496626a5c92541174a4bcc3f8f54e8b49; only the commit message and the texts changed.

## GPT 6.3 Astra

Blocking
1. "behave as before" contradicts B3, D and F. Fixed. The PR now says what stays the same and what changes: "Halted qubes still pick up a new template at once, unnamed disposables still refuse the change while they run, and a pending change survives a qubesd restart. Named disposables now keep their tags too, and a change back no longer leaves `gui-events-max-delay` set."
2. "gets the qrexec permissions of its new template" overstates. Fixed in both bodies and the title: "A compromised qube can then make qrexec calls that dom0 refused before the change", and the title is now "Changing the template of a running qube applies the new tags at once [sec:low]". The administrator's action opens the first sentence.
3. Shutdown and restart conflated. Fixed: Expected says the qube "keeps its `anon-vm` tag while it runs and gets the new tags when it shuts down"; the PR says "the same running qube still gets `Request refused`, and the new tags apply at shutdown"; the limit says "the qube gets these tags anyway when it shuts down".
4. Folds incomplete. Fixed within GitHub's body limit (the PR is now 60,899 characters): the reverted run is folded in full; the unit fold has the summary of all four checkouts and the complete output of the failing one; a new fold has the complete black and mypy output, the pylint rating line and the last line of `./run-tests` on both trees, plus the 50 failing tests (identical on both). The fold says the complete logs are in the proof folder. "Only the header lines differ" is now "differs ... only in the run label and the package release".

Non-blocking
5. "This needs an administrator..." repeats the condition. Fixed: the action is in the first sentence and the sentence is gone from the issue. The PR keeps the `Security grounds:` label, which D4.1 allows and the user asked for (grounds stated explicitly), but no longer repeats the precondition.
6. Defined starting state. Fixed: "Start `anon-whonix`, which is based on `whonix-workstation-18`", and steps 4 to 6 are exactly the commands in the Actual behavior block.
7. Parser result and "the other direction works the same way". Fixed: Actual behavior keeps only the observed trace; the evaluated `ask` result moved to Additional information, worded as "the evaluated policy asks the user instead", next to the Whonix policy's own reason for refusing it; the other direction is one plain sentence there.
8. Additional information repeats Expected. Fixed: the deferral sentence is gone; the mechanism is one sentence with the permalink.
9. "as a deferred netvm change already is". Fixed: "the way the netvm handler records a deferred netvm change".
10. "which only 4.4 allows" and missing limits. Fixed: "Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected", plus one limit sentence: "The test showed no Tor bypass, IP address leak or code execution, and the qube gets these tags anyway when it shuts down."
11. Fold labels. Fixed: "After: built from main fb2b66d8 with this commit" with a plain note on the G3 retry; "Unit tests on main, with the new test, with the fix and with the fix reverted".
12. Commit body tense and actor. Fixed: the body opens with the main clause and the actor ("AppVM and DispVM set active_template to the old template only in their property-set:template handlers, ...") in present tense.
13. Helper design and the power-state check. No change, as recommended; the assumption that no later pre-set handler refuses is recorded in PLAN.md and in this lane's summary.
14. Test registration on `LocalVM.__handlers__`. No change, as recommended.
15. Model line S6. Kept as one line (the required trailer); the warning is answered in the lane summary.

## Gemini 4 Neon

Blocking
1. Regression sentence (and its 13-word subject, the pronouns, the unit test and lint). Fixed as in GPT 1, with short subjects; "Without it" became "Without the commit"; "The new test assertions fail on `main`, and lint passes."
2. PR omits the limits and the 4.3 status. Fixed as in GPT 10.
3. "three arms" and the wrong cause of the container failures. Fixed: new fold titles; the fold now says the 50 tests "need file system tools (`mkfs.btrfs`, `mkfs.xfs`, `mkfs.ext4`) or loop devices, which the container doesn't have" (checked: 13, 12 and 12 `FileNotFoundError`s for the three mkfs tools in `tests.txt`). The proof README says the same.
4. Actual behavior adds examples and shows a command the steps don't run. Fixed as in GPT 6 and 7.

Non-blocking
5. "qrexec's own parser" (W12). Fixed: "the qrexec policy parser".
6. Repetition and the 35-word colon sentence. Fixed: "I reproduced it on Qubes OS 4.4.1 (development). Right after its template changed to Fedora, ..." in both texts; the PR no longer repeats "runs the old system".
7. "it" in the PR's fix sentence. Fixed: "Record the old template in `property-pre-set:template` instead".
8. Additional information length, thematic progression, "I saw no ...". Fixed: deferral overview removed, paragraphs by topic (cause, other effects, policy reason, workaround and limits, related and cc), and the limit is "The test showed no Tor bypass, IP address leak or code execution".
9. "Stock run ... sections A to C" and "stock" in prose. Fixed: "Trace on Qubes OS 4.4.1 (development) with the installed packages", with the three sections described in words; the reverted fold says "the one with the installed package". Fold summaries say "Before" and "After", not "stock".
10. Title over 70 characters. Fixed: 68 characters before the tag.
11. Issue model line lists the patch. Fixed: the issue has its own line without the patch step; the PR keeps it.
12. "Whonix Workstation" (W9). Fixed: "Whonix-Workstation" in every visible sentence of both texts.
13. Commit body opening, length, and the shape WARN. Fixed the opening (main clause first); the body has 10 lines, which I keep because each sentence says why. The shape WARN (31 changed non-test lines) gets its sentence in the lane summary: 17 of them are code, the rest are docstring text and blank lines around the new function and handler.

## Third slot (Claude Opus 5.5, booked as Fable 5.2)

Blocking
1. "changes back ... behave as before". Fixed as in GPT 1.
2. Our tool names in folds. Fixed: the reverted fold no longer shows `compare-arms.sh`; it now carries the complete reverted log and one sentence saying what normalizing shows. Fold titles no longer say "three arms". The `==== arm N` headers inside the verbatim logs stay, as suggested.

Non-blocking
3. Grounds repeat the first sentence. Fixed: the grounds open with "a compromised qube can then make qrexec calls that dom0 refused before the change".
4. PR limits. Fixed as in GPT 10.
5. Brief summary sentence 2 (S6). Fixed as in Gemini 6.
6. "Whonix-Workstation". Fixed as in Gemini 12.
7. Extra examples in Actual behavior. Fixed as in GPT 7.
8. "instead of refusing" without "before" policy lines. Fixed differently: the issue now cites the rule itself (`80-whonix.policy` lines 32-43, permalink at cc2b3689) for the refusal and says "the evaluated policy asks the user instead" after the change; the trace shows the `ask` lines.
9. Three limit sentences. Fixed: one limit sentence, with the 4.3 sentence next to the workaround.
10. Why the refused call matters. Fixed: the issue quotes the Whonix policy's own reason, "to harden against potential IP leaks", with a permalink; no reason is invented for `qubes.GetDate`.
11. Title precision. Fixed as in GPT 2 ("applies the new tags").
12. "only in the class handler", but there are two. Fixed: "AppVM and DispVM set active_template ... only in their property-set:template handlers". Message only; the tree is unchanged.
13. Docstring sentence for `defer_template_change()` ("call it after any check that can refuse"). Rejected: it would change the tree that the unit and live runs tested (38f107f4), for no change in behaviour. Today the only refusing pre-set handler (DispVM's) already runs before the call, and the limit is recorded in PLAN.md and in the lane summary for the shape review.
14. Tracebacks in the unit fold. Rejected: GPT 4 and the user's rule (D2.6: "the exact commands and complete output") ask for complete output, and the failing run's assertion shows the decisive fact: the handler saw `test-inst-template-alt`, the new template.
15. Model line. Fixed: this round's third review is credited to Claude Opus 5.5; the shape round will run with the patch author (Fable 5.2) as author, so its critics are GPT 6.3 Astra, Gemini 4 Neon and an Anthropic model other than Fable. "GPT 6.3 Astra" matches the council records ("actual: gpt-6.3-astra").

## Decision

The tag stays `[sec:low]`: all three critiques chose it, with the four grounds from the live evidence; the arguments for `bug` lower the priority, not the kind (D4.1a). Option A stays. The next round judges the revised texts and commit message on the same tree.
