BLOCKING: none

NON-BLOCKING:
- The QSB-128 sentence doesn't answer the question a maintainer will ask first: is this a duplicate of QSB-128? The norms cite QSB-128's impact line ("show a window ... with a white border instead of a frame in its own color", SECURITY-WRITING.md s. 4), so it is the closest known issue. "4.3.20 has the fix for QSB-128 and is still affected" is also a W3 light verb ("has the fix") with an S3 agentless passive ("is still affected"). | Replace with: "This is a different bug from QSB-128: 4.3.20, which fixes QSB-128, still shows it."
- The limit isn't stated next to the impact claim. The summary says a fake title bar "could" be drawn, but the reader only learns in Actual that a thin band in the qube's real color stays at the top. That band weakens the spoof. SECURITY-WRITING.md s. 4 says limits get the same precision as the impact. | Add to the Brief summary: "A thin band in the qube's own color stays visible at the top."
- The precondition slot is weak (D4.1, "how common"). "The default Xfce desktop is affected." is an S3 agentless passive, and it repeats "I tested only the default Xfce desktop in dom0" under Additional information. The trace shows an empty default `guid-conf` (trace lines 21-26, already cited in FACTS.md). | Replace with "It works with the default GUI settings on the default Xfce desktop." Drop the later repeat, or keep only "I didn't test other desktops."
- Line 7, sentence 2 joins two ideas and has a heavy subject (S2, S1): "In the test, a program running as root in the qube replaced the GUI agent, and I didn't test an application behind the stock agent." | "In the test, a program running as root in the qube took the place of the GUI agent. I didn't test an unmodified application behind the stock agent."
- Line 7, sentence 1 runs to about 32 words over two clauses (S1). | End it after "windows." and add: "The qube could then draw a title bar that names another qube."
- Line 9 turns the verb into a noun (W-level: "the covering"). | "On Qubes OS 4.3.2 the window covered the name and the frame in 5 of 5 tries with 4.3.18 and with 4.3.20. I started the GUI daemon by hand."
- The steps aren't parallel with their lead-in. "The program takes the place of the GUI agent and does this:" is followed by imperatives ("Show", "Send"). Step 1 also has a pronoun chain (W7: "minimize it ... keeps it in its frame"). | Lead-in: "The program takes the place of the GUI agent and sends these messages:". Step 1, second sentence: "xfwm4 keeps the minimized window in its frame."
- "Its test compares `main` with the fix, with `qvm-start-daemon` starting the GUI daemon." The two "with" phrases hide the point: the PR test used the normal start path, unlike the runs here. | "Its test starts the GUI daemon the normal way, through `qvm-start-daemon`, and compares `main` with the fix."
- The Models used line has to match the final record. The review list has the round-1 critics (Opus 5.5, Astra, Neon). If round 2 has a critic family that round 1 didn't, the line has to name it at submission (PLAN.md decision 11). | Rebuild the review list from the round-2 council record before posting.
- Follow-up, outside this artifact: the PR #193 body says "with the installed `qubes-gui-daemon` 4.3.20". This issue says, correctly per trace run 3, that a signed 4.3.20 binary from current-testing was started by hand. | When PR #193's body is rewritten, use the issue's wording.

Checked and correct:
- The fold is identical, line for line, to trace lines 3-11, 31-48, 69-86 and 107-135, with `t42-gui-vm` renamed to `test-qube` 5 times.
- 5/5 for 4.3.18 and for 4.3.20 matches the trace, and so does 0/5 for the workaround started by `qvm-start-daemon`.
- The steps match FACTS.md: CREATE, MINIMIZE, UNMAP, S09 as one write, then the 400x300 and 600x450 configure messages.
- The issue has no comments, so no quoted sentence is touched.
- The title is unchanged. `[sec:high]` matches the maintainers' `security` and `P: major` labels.
- style-check: 0 FAIL. Its one WARN is the title prefix, which PLAN.md decision 7 leaves as it is.

CHOICE: n/a. The artifact offers no options. The plan's option A (a pointer issue with a reproduction and one fold) is what maintainers would prefer, per ben-grande's 12 Dec comment and the 42% vs 28% fix rate for issues that show code, in PLAN.md and ISSUES.md.

VERDICT: ready after the non-blocking changes
