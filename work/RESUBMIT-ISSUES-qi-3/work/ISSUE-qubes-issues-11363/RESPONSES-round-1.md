# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11363

Revision after this round: Claude Fable 5.2 (most edits), Claude Opus 5.5 (refusal fallback for Fable in the turn that wrote this file: the pronoun fix in Additional information, the model line, and this file). Body checked again with style-check: 0 FAIL, 0 WARN.

G = openai/gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, one request shown as the cause of the Calculator process. Fixed. Actual behavior now says: "The call returned 0, and Calculator was running in `win11` afterwards. In my run this request was one of eight, sent one after another. These lines are from the log of that run:". The excerpt shows the process-list heading, so the reader sees that the listing came after all eight requests.
- G-B2, "the prompt can't show what will be opened". Fixed with the critic's wording: "The default policy asks the user before such a call to an existing qube, and the prompt doesn't show the URL." This states what the prompt shows, not what it could show. The URL reaches the service on its standard input after the policy decision, so the confirmation dialog has only the source, the target and the service name. The default policy lines are linked in Additional information (`90-default.policy` L52-L53 at 16d5a73). Brief summary now says that the live test used a policy rule that allows the call.
- G-B3, undeclared path shortening in the fold. Fixed. The fold now ends at the process list after the requests, before the screenshot lines, so no path is shortened. The text says where the fold starts and ends ("from the hash of the tested program to the process list after the requests") and names its one substitution (the two test qube names).
- N-B1, same point. Fixed as G-B3.
- N-B2, error 0x2 against the folded run. Fixed: "In an earlier run a request without the NUL byte failed with error 0x2 (file not found), but in the run below the same request returned 0." Checked: earlier stock log lines 12-15 (`file://` URL of calc.exe without NUL, error 0x2, exit code 2); final stock log, the same request with exit code 0. The fold is no longer called "the whole run".
- N-B3, "the started program gets no arguments" was broader than the code. Fixed: the sentence now says what `open-url.exe` does, "It passes no separate arguments" (`ShellExecuteA` with `lpParameters` NULL, open-url.c L51 at 02d51a1). Nothing is claimed about what a URL handler does with quotes.
- O-B1, harness lines in the fold. Fixed. The fold starts at the `open-url.exe` hash and ends at the first process list. The run tag, the cleanup before the run, the `AUDIO` and `qubes-guid` lines, the screenshot line and the second process list are gone.

## Non-blocking

- G-NB1, opening sentence. Fixed: "A compromised qube that may open URLs in a Windows qube with Qubes Windows Tools can run local programs in that other qube instead. It sends the path of a program in place of a URL."
- G-NB2, "Only Windows qubes with Qubes Windows Tools are affected". Fixed: deleted; the precondition is in sentence 1.
- G-NB3, release line. Fixed: "Qubes OS 4.3.2 (`qubes-windows-tools` 4.3.0-1 from current-testing)", from the proof README ("r4.3 current-testing").
- G-NB4, Expected behavior wording. Fixed: "The Windows qube should refuse the request, as a Linux qube does." The Linux link now covers L5-L15.
- G-NB5, "The whole request is the file to open". Fixed: rewritten as what `open-url.exe` does; the 0x2 failure is tied to the earlier run (see N-B2).
- G-NB6, keep the fix details in the PR. No change needed; the issue links PR #20 and keeps one fold.
- G-NB7, model line. Fixed: "finding by a model not recorded" (attribution.json has no model for the finding); the "review of the first version" entry is gone; the review entry names this council's critics.
- G-NB8, PR #20 carries another tag. Out of scope for this text, and already its own item: the cross-family kind review queued `SEC-KIND-XFAM-QubesOS-qubes-core-agent-windows-20.json` (retitle to `[sec:mid]`), so the issue and its fix PR end with the same tag.
- N-NB1, unclear "It" and the appositive in sentence 1. Fixed by the new sentence 1; "It sends" follows a sentence whose subject is the compromised qube; "a URL" matches the singular.
- N-NB2, "the user confirms". Fixed: "The default policy asks the user before such a call to an existing qube".
- N-NB3, "The program also doesn't terminate the string it read". Fixed: the sentence now directly follows the other sentence about `open-url.exe` ("It passes no separate arguments..."), so "It" has one antecedent, and the verb is present tense ("reads"). The sentence about the started program moved to the end of the paragraph.
- N-NB4, naming in steps 1 and 2. Fixed: `win11` in a parenthesis in step 1, as `fedora` in step 2; step 2 names `qubes.OpenURL`.
- N-NB5, unlabelled output in Actual behavior. Fixed: "These lines are from the log of that run:".
- N-NB6, repository and `release4.3`. Fixed: "from current-testing" on the release line, and "The `release4.3` branch has the same code." (PR #20: "`release4.3` (`v4.2.2`) has the same `open-url.c`").
- N-NB7, where the `cmd.exe` window is shown. Fixed: "The test record has both runs and a screenshot with the Calculator and `cmd.exe` windows."
- N-NB8, model line and S6. Fixed; style-check gives no WARN on it now.
- N-NB9, permalink ranges. Fixed: L5-L15 for the Linux service, L34-L57 for `open-url.c` (to `return ERROR_SUCCESS;`).
- O-NB1, Actual excerpt. Fixed as G-B1. The meaning of the return code is in Additional information: "it returns 0 only when the shell accepted the request" (open-url.c L51-L57).
- O-NB2, PROOF_URL missing. Rejected: this issue has no new proof folder. Its runs are in the linked test record at 65c5360 (both stock runs and the screenshot). The PROOF_URL note in the shared question applies to #11365 and #11371.
- O-NB3, `release4.3`. Fixed (see N-NB6).
- O-NB4, privilege of the started program. Fixed in Additional information: "The started program runs in the session of the Windows user, an administrator in my test." (proof README: "cmd.exe window opens (Administrator account)"). Kept out of Brief summary, which carries the four grounds only.
- O-NB5, `@dispvm`. Fixed: "The default policy allows a call to a new disposable without a prompt. The program then starts in that disposable.", with the policy permalink (L52-L53).
- O-NB6, S2/S6 in sentence 1. Fixed (see G-NB1).
- O-NB7, summary repeats the title. Fixed (sentence deleted).
- O-NB8, W7/W9 "The program also". Fixed (see N-NB3).
- O-NB9, `#L34-L57`. Fixed.
- O-NB10, where the policy line goes. Fixed: "Add this line to `/etc/qubes/policy.d/30-user.policy`:".
- O-NB11, model line. Fixed (see G-NB7).
- O-NB12 and O-NB13, quoted text and fact checks. No change needed. The thread has no comments; no quoted sentence exists.

## Choice

All three critics chose option A of PLAN.md (short issue with one fold of the run without the fix, the PR carries the fix). A is kept.
