# Responses to council round 3: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Writer of the round-4 text: Claude Opus 5.5, after the model switch at 18:47 UTC, revising the text Claude Fable 5.2 wrote. Round 4 runs with `--author anthropic/claude-opus-5-5`: GPT 6.3 Astra and Gemini 4 Neon are the independent critics, and Claude Fable 5.2 reviews a revision of its own text. Critics of round 3: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.

## openai/gpt-6.3-astra

Blocking
1. "reach the remote desktop" overstates a listener test. Fixed: "it can reach the desktop socket of the remote without a desktop grant", and the setup says a listener stood in for Xpra.
2. Lines 163-164 and the test claim. Fixed: the sentence about lines 163-164 is gone from the issue; the proof page keeps it with its limit (a policy resolution, not a menu sync). The test sentence is now about lines 160-162 only: "The existing tests pass either way, so none of them covers a direct call."

Non-blocking
1. Title and tag. Kept.
2. Heavy subject. Fixed: "A compromised qube that may call RemoteVMs".
3. "This matters once". Fixed: a new paragraph opens with "The bypass matters once ...".
4. The agent's limits. Fixed: "Exec stays limited to the programs on the allow list of the agent, and FileCopy to its allowed directories. In the test, the agent refused UnlockData and RekeyData, which it keeps for the console."
5. Version twice. Fixed: once, in the setup.
6. One visible example. Kept.
7. The `[C1]` sentence; the SSH-state sentence. Fixed: the `[C1]` sentence now quotes what the note says (see Opus 2), and the SSH-state comparison is only on the proof page.
8. The editing checklist. Fixed: "Deleting the allow rules on lines 160-162 closes the bypass. The comments that describe a second lookup would go with them, and the deny on line 165 stays."
9. Test location. Fixed: "a regression case in the existing policy tests".
10. Folds. Kept, with the role names, the negative controls and the note on the second RemoteVM.
11. Model line. Kept on one line.

Choice (1A-4A; the narrower, suite-tested correction): as the text.

## anthropic/claude-opus-5-5

Non-blocking
1. "the test" and "the live run". Fixed with your sentence: "The live run used qubes-core-qrexec 4.3.15, the `relay-call` and agent of release v0.2.3, and a hand-written copy of the rules of `08470ce`."
2. The `[C1]` note was misstated. Fixed with your wording: "Its note `[C1]` on line 158 takes that lookup for granted and leaves open only which source it sees."
3. "The policy sets Exec to `ask`". Fixed: "The policy defaults Exec to `ask`".
4. Heavy subject. Fixed.
5. "This matters". Fixed.
6. Paragraph 1 too long. Fixed: grounds and mechanism in paragraph 1, the precondition, defaults, desktop guide and agent limits in paragraph 2.
7. The run of line numbers. Fixed.
8. Lines 163-164. Fixed: dropped from the issue.
9. The test sentence. Fixed with your wording.
10. The run-3 fold. Kept, one fold per run, as Astra asked.
11. The second RemoteVM in the folds. Fixed with your sentence in the first fold.
12. `TRACKER_SHA`. As `POSTING.md`.
13. Model line warning. Noted in the lane note.

Choice (issue now, PR to follow without waiting): the PR is a follow-up for an implementation lane with a Claude Fable 5.2 patch; SUMMARY.md records it with your reasons.

## ai-gateway/gemini/gemini-4-neon

Non-blocking
1. Test scope; truncated parser block; the new head. Fixed: the test sentence covers lines 160-162 only; the proof page now includes the whole parser output; the proof index says that the head moved to `44d565d` (PR #93, a CLI pin bump) and that the cited files are unchanged (`git diff 08470ce 44d565d` is empty for them).
2. The desktop mechanism and the FileCopy limit. Fixed: "The agent opens the desktop stream for any relay certificate, without an entry in its service list." and the FileCopy directory limit.
3. Test-file count. Fixed: no file names in the issue.
4. S2 and W7. Fixed.
5. Dense paragraph 1. Fixed: split, with the grounds and the reproduction sentence kept in paragraph 1.
6. Setup naming, the `EXIT` line, the daemon link, the checks. Fixed: the relay qube is named `relay` in the setup; the text says that the test script added the `EXIT` line; the daemon link covers lines 1203-1277.

Choice (issue now, PR without waiting indefinitely; delete 160-164): the issue proposes 160-162 only, which two critics prefer as the change that the suite and the parser check cover; lines 163-164 stay on the proof page as information.

## Checks

`style-check.txt`: 0 failures. The one warning is the long `Models used:` line.
