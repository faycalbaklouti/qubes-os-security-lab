# RESPONSES: RESUBMIT-ISSUES-qi-1-11331, round 1

Author of the draft and of this revision: anthropic/claude-opus-5-5.

Checked in the lab host's clone of qubes-core-qrexec at tag v4.3.15 (commit 205db68a), `daemon/qrexec-daemon.c`: `policy_pending_max` starts at -1 (line 100); the search for the received ident runs over slots 0 to `policy_pending_max` (603-609); when nothing matches, the error line prints `policy_pending[i].params.ident` with `i == policy_pending_max + 1` (610-612); releasing a call clears only `pid` (839), and `policy_pending_max` goes down only while it is above 0 (840-842). So the line names whatever the slot after the last one in use last held. That is empty if the slot was never used, and an old ident otherwise. Fable's reading in B2 is right, and the old steps (prompts left open) would print an empty ident.

New evidence for this revision (run by Claude Opus 5.5 in this lane, 14 Dec 2026 21:30 UTC): on a Qubes OS 4.3.2 dom0 with the stock `qubes-core-qrexec-dom0-4.3.15-1.fc41` (the version in R4.3 current), as the dom0 user, `python3 connect.py sys-firewall` with the ident `UNMATCHED`, then `grep ... /var/log/qubes/qrexec.sys-firewall.log | tail -n 1`, printed `Connection with ident SOCKET15 not requested or already handled`. Nothing was started, changed or removed; the only effect is that log line. The transcript is the new fold (`fold-4.3.15.txt`; the host line is kept apart) and a proof folder for the tracker (`proof-for-publish/QubesOS__qubes-issues__11331__stock-4.3.15/`).

## openai/gpt-6.3-astra

B1. No observed trace. Accepted, with today's run instead of the old trace B: the old trace names lab qubes, and its steps (256 calls against a GUI qube whose `policy.Ask` only sleeps) are not the ones the issue gives. The fold now holds the complete transcript of the two steps as written, with a raw-log link to the new proof folder (`TRACKER_SHA` on purpose: the judge publishes the folder and replaces it with the tracker commit).

B2. The grant sentence overclaims. Accepted: the sentence is gone. The text no longer explains why 256 pending calls were not reached; it says only "I didn't hold 256 calls pending on a live system."

B3. The full-table claim lost its evidence. Accepted: "Only [a UBSan harness](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log) around `qrexec-daemon.c` showed the read past the table." The live run and the sanitizer finding are separate sentences, and the PR's own test is named in the Fix line.

N1. Release line. Accepted in part: "R4.3 (`qubes-core-qrexec-dom0` 4.3.15-1)". The project's form is the release plus the package version (ISSUES.md rule 3), so "4.3.2" is left out.

N2. First sentence: name the daemon and what it logs. Accepted: "The qrexec daemon of a qube logs the wrong call identifier when a dom0 program sends it a connect message for a call that isn't pending."

N3. Condition next to the mechanism. Accepted: "With all 256 slots in use, that slot lies past the end of the table, so the daemon reads outside it."

N4. Trust boundary and `[bug:low]`. Kept: "Only dom0 programs can send this message, so this isn't a security issue."

N5. Step 1 points to #11399; `work` and `personal` assumed. Accepted: no setup step is left. The code shows any running qube's daemon gives the wrong line, so the steps use `sys-firewall`, which runs on a default install.

N6. The manual setup differs from the recorded run. Accepted: the steps are now exactly the recorded run.

N7. Expected and Actual wording. Accepted: Expected says "the identifier the daemon received"; Actual opens with "In my run, the log named another identifier:".

N8. Evidence sentences. Accepted in a different form: the wrong line is today's run in the steps; the UBSan sentence names the harness as the only source of the read past the table.

N9. "and also fixes #11399". Accepted: dropped.

N10-N12. Split diary, model line, checker warning. Kept as you advise; the model line now has "verification by Gemini 4 Neon and Claude Opus 5.5" (see Gemini B4) and "(title first written by Gemini 4 Argon)" (see Fable N6).

## ai-gateway/gemini/gemini-4-neon

B1. Grant explanation. Accepted (see GPT B2).

B2. UBSan claim without its link. Accepted (see GPT B3).

B3. Steps not self-contained and not producing the shown line. Accepted: two self-contained steps, run as written; the summary says the daemon logs "the identifier left in the table slot after the last one in use", which covers the empty case without claiming one.

B4. Verification credit. Accepted: "verification by Gemini 4 Neon and Claude Opus 5.5" (the earlier live run of QubesOS/qubes-core-qrexec#256 and today's run are both Claude Opus 5.5's).

N1. "that line", hidden agent, possessive on the daemon. Accepted: the daemon is the subject of each summary sentence, and the socket sentence became "Only dom0 programs can send this message".

N2. Step 4 without a verb. Accepted: "Show the last matching line of the log of that qube:".

N3. Bare code block in Actual. Accepted: one lead sentence. The read past the table is not in Actual because it was not observed live (D3.6); it is in Additional information with its link.

N4. Cause pointer. Accepted: "The error line prints the table entry where the search stopped ([code at v4.3.15](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L603-L612))."

N5. Passive evidence sentences, "real". Accepted (see GPT N8); "real" is gone.

N6. Fold. Accepted (see GPT B1). PLAN.md's reason for rejecting option B was wrong for this issue (its current body has no folds); PLAN.md now says so.

N7. Release suffix; the `L3` prefix in the test ident. Accepted: "4.3.15-1"; the ident is now `UNMATCHED`.

## anthropic/claude-fable-5-2

B1. Grant sentence. Accepted (see GPT B2). Your reading of `call_socket_service()` is not needed any more, because the text no longer gives a reason.

B2. Steps don't print the Actual line. Accepted: I ran steps 1-2 as written on stock 4.3.15 and pasted the line (see above). The summary describes the leftover-slot behaviour, which matches the code you cite.

B3. UBSan link. Accepted (see GPT B3), with the link on the words that name the harness.

N1. Step 1 sends the reader to #11399. Resolved: no policy setup is needed now.

N2. Name `MSG_SERVICE_CONNECT` in step 1. Accepted: "It sends a `MSG_SERVICE_CONNECT` with an identifier that no call is waiting for:".

N3. Step 4 imperative. Accepted (see Gemini N2).

N4. Agent in the mechanism sentence. Accepted (see GPT N3).

N5. Two-step version. Accepted, after running it (see above).

N6. Text credit for Gemini 4 Argon. Accepted for the title: "text by Claude Opus 5.5 (title first written by Gemini 4 Argon)". The script came from the earlier live run of QubesOS/qubes-core-qrexec#256 (Claude Opus 5.5) and now has a new ident; the Expected sentence is rewritten.

N7. Review list before critics finish. The judge removes any critic named there who returns no review.

N8. Title. Not changed under the brief; recorded in SUMMARY.md for the orchestrator.

N9. "[Live run](...)" label. Resolved: that link is gone; the fold ends with "Raw log: run.txt".

N10. Keep the fold out because the raw trace names lab qubes. Resolved differently: the fold now holds today's transcript, which names only `sys-firewall`.

style-check (wrapper with spaCy) --kind issue: exit 0. WARN title prefix (brief: title unchanged). WARN S6 on the `Models used:` line (fixed-form trailer). [low] W7 on "It logs the identifier ...": "It" is the daemon, the subject of the sentence before. The proof README passes with 0 warnings.
