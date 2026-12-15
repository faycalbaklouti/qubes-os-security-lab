# RESPONSES: RESUBMIT-ISSUES-qi-1-11318, round 2

Author of the revision: anthropic/claude-opus-5-5. Revised `body.md` built from `body.src.md` and trace 10 (ranges 2-16, 28-104, 106-180, 204-251; renames and comment rewording declared in the text). style-check: exit 0; WARNs: title prefix (brief), and S6 on the `Models used:` line, whose one-line form the disclosure rule fixes.

## ai-gateway/gemini/gemini-4-neon

B1. "has to be halted" is false and beyond the evidence. Accepted. The sentence is gone. Additional information now says what was tested ("I tested only a qubesd restart with the named disposable shut down"), what the paused preloaded disposables showed right after the restart, and, with "probably" and a code link (net.py L746-L758 at v4.3.53, where qubesd re-sends running qubes' rules when their net qube's QubesDB is created), what will happen to them later.

B2. Restore claim too broad, "bare-metal" framing. Accepted. "In the restore test of QubesOS/qubes-core-admin#1000, the restored disposable still listed `drop` but had no `firewall.xml`. That test didn't check network access." No host type in the prose.

B3. Trace edits not fully declared, spurious `[...]`, orphaned preload block. Accepted. The declaration now covers the renames, the log path and the rewording of the outside-machine comments, and calls the fold an excerpt. The spurious marker is gone (the preload range now runs 106-180 without a gap). The preload block now has its pre-restart part (lines 106-122) as well as the post-restart part; line 105 is left out because it carries an internal test name. The setup lines with lab paths and the preload request (lab file names) stay out; each cut shows as `[...]`.

N1. Pronoun and timing mismatch. Accepted: "After the restart, the disposable has the default `accept` rule instead of the rules it copied from its disposable template, and the net qube applies that rule when the disposable next starts."

N2. Precondition imprecise. Accepted: "whose disposable template had a `drop` rule set by the user".

N3. Six-sentence summary. Accepted: three sentences; the net-qube boundary is in sentence 1; the separate test-setup sentence is merged into the observation.

N4. Tense, four-clause cause, caveats, "of step N", self-reference. Accepted: Actual is in the past tense; the cause is two sentences; the caveats are one paragraph that starts with what was tested; "the request in step 4"; "The trace below is an excerpt of this run".

N5. Step 4 pasteability, workaround scope. Accepted: step 4 has its two commands; the workaround is stated as the principle ("save the intended rules on the named disposable itself"), with the trace's end as the example.

N6. Package release precision. Accepted: `4.3.53-1`.

## anthropic/claude-fable-5-2

B1. "The bug needs a named disposable" and "has to be halted" are unshown limits. Accepted, close to your replacement text (see Gemini B1). The summary says what was shown: "I tested a named disposable whose disposable template had a `drop` rule set by the user". I checked your code reference at v4.3.53 before using it.

N1. Title contradicts the body; priority. Out of scope for this lane (brief), already recorded in SUMMARY.md for the orchestrator. Also recorded: core-admin#1000's first lines still claim reboot and restore and "full network access"; that PR body needs its own rewrite.

N2. How common. Accepted via "set by the user".

N3. S3, W7 in the loss sentence. Accepted (see Gemini N1).

N4. W9 "template". Accepted: "disposable template" in the summary and the cause.

N5. Backup sentences read as a contradiction. Accepted: the backup clause now says only that `qvm-backup` has no rules to save; the restore result is its own paragraph. I did not add "probably because the restore creates it from its disposable template again": no run checked that.

N6. "has no firewall.xml" reads as removed by the restart. Accepted: "it never had a `firewall.xml` file".

N7. Undeclared comment rewording. Accepted: "wrote `server` for the machine outside Qubes OS".

N8. tcpdump start command cut. Accepted: lines 28-35 (tcpdump start and check) and the positive control from `personal` (37-60) are in the fold.

N9. Where the run took place. Accepted in the fold summary: "on Qubes OS 4.3.2 in a virtual machine".

N10. core-admin#1000 body. Out of scope (see N1).

N11. Model line. Kept the critics whose round-2 reviews returned (all three). The title is unchanged, so the line now says "text by Claude Opus 5.5 (title first written by Gemini 4 Neon)" (GPT N7).

N12-N15. Quoted text, agreed decisions, trade-offs, checker. Agreed; the caveats are now one paragraph that starts with "I tested only ...". The detectors run on this host.

## openai/gpt-6.3-astra

B1. "has to be halted". Accepted (see Gemini B1); wording close to yours.

B2. Restore claim states an enforcement result. Accepted, your wording.

B3. "gets the default `accept` rule at its next start" puts the change at the wrong event. Accepted: the change happens at the restart; the net qube applies it at the next start (trace lines 126-136 show `accept` before `qvm-start`).

N1. Repeated precondition. Accepted (see Fable B1).

N2. Reboot sentence ambiguous. Accepted: "A reboot restarts qubesd too, so it will probably have the same effect", inside the "I tested only ..." paragraph.

N3. Cause sentence. Accepted, two sentences.

N4. `SERVER` substitution, repeated action. Accepted: "Replace `SERVER` with the address of a web server outside Qubes OS that listens on port 18080"; step 4 has its commands.

N5. Actual comparison. Accepted: "The server received only the request sent after the restart." and "each request used its own path".

N6. Workaround as tested sequence. Accepted: stated as a principle; the trace shows the sequence.

N7. "the run of the steps above". Accepted: "an excerpt of this run".

N8. Agreed decisions. Kept.

N9. Authorship history. Accepted: "(title first written by Gemini 4 Neon)".

N10. Title and priority. Recorded separately (see Fable N1).
