BLOCKING: none

NON-BLOCKING:
- Brief summary, sentence 2 says the run "gives the restored qube root access" without saying where. A reader has to work out that the root access is in the target. This weakens the boundary ground, which D4.1 asks to state in the first lines. | Replace with "If its name matches the management qube name for a qube outside the backup, the next qubesctl run for that qube starts the restored qube and gives it root access in that qube."
- "I tested it in a KVM VM." breaks W7. "It" points back to the previous main clause, so it reads as "I tested paranoid mode". The sentence also leaves out the release that the run's result depends on. | Replace with "I tested this on Qubes OS 4.3.2 in a KVM VM."
- The manual permalink starts in the middle of a sentence. At 9bd168a0, line 34 begins "verified, and that step is designed to be safe". The claim rests on lines 34-38: the passphrase "does not protect against a backup that was itself created maliciously … use --paranoid-mode". Starting at L32 gives the reader that whole thought. | Change `#L34-L39` to `#L32-L38`.
- The tense in Actual is inconsistent (S4). "now contained" mixes the present adverb "now" with a past verb. "The qrexec policy log shows" puts a single recorded run in the present, next to "qubesd logged". | Use "After the run, `/tmp/root_proof` in `work` contained:" and "The qrexec policy log recorded the call to `work`:".
- Step 3 gives two actions in one numbered step: "Locate … Compare …". D3.5 asks for one action per step, and steps 1 and 2 follow that. | Split it into step 3 ("Locate the recorded `qubesctl … test.ping` call.") and step 4 ("Compare the next file check with the qubesd and qrexec entries.").
- "unexpected management qubes" in the check paragraph breaks W9. The thing the check finds is an app qube that only carries the management name, so calling it a management qube repeats the confusion the issue reports. Elsewhere the body uses "management qube name" for the name. | Use "To check for unexpected qubes named `disp-mgmt-…`, run …".
- Trade-off: log-inspection steps against steps that start from creating the qube. Maintainers ask for steps "from creating the qube" (qubes-issues#11042), and D3.5 says the same. On the other side, PR #50 is open and is meant to carry the explanation (ben's steer, AGENTS.md 7d), and running an untrusted-service setup is out of scope for this text. Given that the PR exists, maintainers would accept log inspection. The test record link under Additional information already leads to the scripts. | No change.
- Trade-off: the length of Brief summary against the four grounds. It is about 80 words over two paragraphs, while human summaries have a median of 36 (ISSUES.md s. 4). Each of the five sentences carries one of the D4.1 grounds: attacker and control, boundary, precondition and CLI-only rarity, and what was shown. Maintainers would accept the length for a sec item, because a missing ground draws the question "what security issue is" (qubes-issues#9044). | No change.
- I checked these facts and they hold:
  - **Logs:** every visible and folded line matches restore.log and arm-stock.log once the two declared name substitutions are applied. The fold contains no lab qube name, host name or run ID.
  - **Restore dialog:** restore.py at d7d1016f, lines 179-194, sets only the use-default-template, use-default-netvm, ignore-username-mismatch and verify-only options. The file has no paranoid option.
  - **Expected:** the Salt doc anchor exists and contains "salt-ssh is started from a temporary qube".
  - **Models line:** the review credits match the completed reviews. Those are the earlier review by Opus 5.5, round 1 (GPT 6.3 Astra, Opus 5.5, Gemini 4 Neon), round 2 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; Fable refused) and round 3 (Gemini 4 Neon, Opus 5.5, Fable 5.2, all `ok`). The text credits match CONSTRAINTS.md and the round-2 and round-3 responses.
  - **ben-grande mention:** none is needed, because D3.10 covers only newly filed issues.
  - **Style WARNs:** the title WARN and the S6 WARN on the models line come from requirements fixed by the task (CONSTRAINTS 1 and 6). | No change.

CHOICE: n/a. The artifact offers no options. On the one open trade-off, I'd keep log inspection over scripted reproduction because PR #50 carries the explanation.

VERDICT: ready after the non-blocking changes
