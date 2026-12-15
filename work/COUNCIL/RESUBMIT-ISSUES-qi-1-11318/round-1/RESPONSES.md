# RESPONSES: RESUBMIT-ISSUES-qi-1-11318, round 1

Author of the revision: anthropic/claude-opus-5-5 (the session runs on Opus 5.5 after a Fable 5.2 provider failure). The revised text is `ISSUE-qubes-issues-11318/body.md`, built from `body.src.md` plus a checked excerpt of trace 10 (`scratch/build_body.py`: output lines in code blocks must exist in the trace after the declared renames, and lab vocabulary is refused). style-check `--kind issue`: exit 0; the one WARN is the title prefix.

Choice after this round: option A amended, as GPT and Gemini asked and Fable allowed: decisive verbatim lines in Actual and one fold of this issue's own stock run (trace 10), raw file linked in addition. Recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

B1. Restart, reboot and restore claimed as shown. Accepted. The summary claims only the shown case: a named disposable started after `systemctl restart qubesd` reached the server. Additional information gives the other two in their real status: a reboot restarts qubesd, so it "will have the same effect", and "I tested only the restart"; a restore alone doesn't open the disposable ("in the bare-metal test of the PR below, the restored disposable still listed `drop`, but without `firewall.xml`").

B2. "full network access" and the HTTP sentence overstate. Accepted. "full network access" is gone. Actual says: "The server got no request in step 2, but it got the request of step 4 and answered it", which is what the listener log in the trace shows (0 hits, then 1), with the two curl results as verbatim lines.

B3. No fold. Accepted. One `<details>` with the run (versions, setup of template and named disposable, baseline, restart, start, request), the listing of the disposables that stayed up across the restart, and the workaround. Lab qube names are renamed to the names of the steps and the server log path is shortened, both said in the sentence before the fold. The setup lines with lab paths and the preload request (lab file names) are left out; the full file is linked.

N1. Long subject, use case, passive recap. Accepted: "A compromised named disposable can get network access after qubesd restarts, even when its disposable template's firewall drops everything." The untrusted-files example and "This was shown" are gone.

N2. "keeps the rule only until qubesd loads it again", notification claim. Accepted: "the disposable loses the rules it copied from its template when qubesd restarts"; the notification claim is dropped; the workaround (rules saved on the disposable itself survive) is stated.

N3. Commands differ from the recorded run; no file check, no network step. Accepted: the steps are now the traced commands in order (netvm property, baseline start and request, shutdown, restart, listing, `ls`, start, request), in four numbered groups.

N4. Mechanism sentence. Accepted: "When qubesd creates a disposable, it copies the template's rules before the disposable has a directory, and it doesn't write them to `firewall.xml` once the directory exists."

N5. "which also shows the run with the fix". Accepted: "Proposed fix, with its own before and after tests: QubesOS/qubes-core-admin#1000."

N6. Headings, release, current state, model line. Agreed. Model line from work/attr-11318.json (finding Gemini 4 Carbon, verification Kimi K3, earlier review Claude Opus 5.5) plus this council's critics with a valid critique; text by Claude Opus 5.5.

N7. Title. Agreed: unchanged under the brief; the body now separates the shown trigger from the other two the title names.

## ai-gateway/gemini/gemini-4-neon

B1. Unqualified restore claim. Accepted (see GPT B1).

B2. Precondition scope missing. Accepted: "The bug needs a named disposable whose disposable template has firewall rules of its own." I did not add "the default configuration is not affected": no run checked the rules of every disposable template a default install creates, and D4.1 asks for grounds from evidence.

B3. Steps, Expected and Actual don't match; no output. Accepted: the steps include the `ls` and the start and request; Expected and Actual cover only what the steps produce; Actual has the curl and listing lines.

B4. No fold, PR pointer wrong. Accepted (see GPT B3, N5).

B5. D0 faults and repetition. Accepted: one statement of the restart effect; no Qubes-basics sentence beyond the boundary ("The net qube enforces these rules, so the disposable can't lift them itself"); "offline" framing gone; no eight-word subject; the unclear "it" in "until qubesd loads it again" is gone.

N1. Passive test vocabulary. Accepted ("I tested it on R4.3 ..."). The release stays in the summary once, because the checker and D4.1 need what was shown there.

N2. Formatting and terms. Partly accepted: qubesd is plain throughout the prose; "Qubes OS" not "Qubes"; "net qube" for the enforcing qube. The package version stays `4.3.53`, the form the release heading takes in the project's reports (`templates.md`: `qubes-core-dom0 4.3.53-1` is one example, the trace has the full NVR).

N3. HTTP sentence inside the cause paragraph. Accepted: the result moved to Actual.

N4. Numbering, redundant reset, template name. Accepted: numbered steps; the `reset` is gone. `fedora-44-xfce` stays: it is the template of the recorded run and a current Fedora template.

N5. Workaround. Accepted: "Workaround: set the rules on the named disposable itself, for example ... This writes `firewall.xml`, and the rules survive the restart, as the end of the trace shows."

N6. Model line reconciliation. Accepted: only critics with a valid critique are named; this round all three returned.

## anthropic/claude-fable-5-2

B1. Restore never shown. Accepted (see GPT B1).

B2. The needed condition (disposable halted across the restart) is missing; Actual states what the steps don't produce. Accepted. The steps shut the disposable down before the restart and start it after; Additional information says "The disposable has to be halted during the restart: in the same run, disposables that stayed up across the restart listed `accept`, but sys-firewall still had their `drop` rule" (trace lines 163-180, in the fold). "the disposable has full network access" is gone.

N1. How common. Accepted (see Gemini B2).

N2. Attacker in the project's form. Accepted: "A compromised named disposable".

N3. Use-case sentence. Accepted: replaced by the boundary sentence with "net qube".

N4. No verbatim output. Accepted.

N5. Result told twice. Accepted: once in the summary as a sentence, once in Actual as output.

N6. Workaround. Accepted.

N7. Steps joined with `&&`, differ from the trace. Accepted: one command per line, the traced commands.

N8. W7, W9. Accepted.

N9. "[Full trace]" label. Accepted: "The trace below is the run of the steps above, followed by the workaround ([full file](...))".

N10. Model line. Accepted.

N11. Title and priority. Out of scope for this lane (brief: title changes only where the kind tag changed). Recorded in SUMMARY.md for the orchestrator: title prefix, "or backup", and whether `:high` has a D4.4 signal.

N12. Dropping the 16 KB fold. Not followed: the other two critics block on a missing fold, and D3.7 asks for the one fold when an issue claims a live result. The fold is a cleaned excerpt, not the old 16 KB block.

N13. Quoted text. Agreed: no comments.

N14. Detectors did not run. Re-run: style-check on aws2 runs the detectors now (D0 warnings printed and fixed; the last run has 0 failures and one WARN, the title).
