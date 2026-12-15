# RESPONSES, council RESUBMIT-PROSE-core-admin-1036, round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5, the same model). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon. anthropic/claude-fable-5-2 failed or refused (empty answer) and counts as not done.

All three choose option B and complete per-run traces with internal names scrubbed. This PR's proof is older than the other three and its run files carry lab labels, the lab qube names and a header line with "nested" and KSM, so "complete and scrubbed" needed a rule. The folds now carry, byte for byte from tracker commit a66993cb, for each of the three runs the complete event log, the sleep record and the three watcher logs (rule list, QubesDB, nftables), none of which has an internal name, plus the analyzer summary from its fourth line on. The first three lines of each summary name the run, the test system (with the lab name, "nested" and KSM) and the installed packages (with the build tag), and the fold says they are left out. The same is done for the three earlier runs. Files that carry lab qube names (environment, states, the journal line) are linked, not pasted. The body is 40,140 characters.

## openai/gpt-6.3-astra

B1. F2 omits output. Accepted (see above). This PR's logs have no failed counter; the one anomaly, the lost capture file of the first run, is named in its fold with the link to `pcap-check.txt`.

B2. QubesDB removal against enforcement. Accepted. The table column says "The rule left the QubesDB of the net qube", and the sentence after the table says: "The second row isn't zero, because the net qube applied the update only 29.6 s after the wake-up."

B3. Release, package and environment; KSM. Accepted. Visible: Qubes OS 4.3.2, the unmodified `qubes-core-dom0` 4.3.53-1, a package built from v4.3.53 plus this change, the package installed again, 4.3 affected and the cherry-pick. KSM, from the run records, is in the setup paragraph of the first fold, in a timing sentence: "The test system ran Qubes OS 4.3.2 under KVM, with KSM on in the host, so its timing within seconds can differ from real hardware. The results that carry the claim differ by minutes."

NB1. Consequence first. Accepted: "The net qube keeps allowing traffic under a temporary firewall rule after the rule has ended, if the system was suspended while the rule was active." No command in sentence 1; the second sentence says dom0 already lists the rule as ended.

NB2. Long subject in the grounds. Accepted: "software in a compromised qube controls what the qube sends, and the user restricts that qube with firewall rules." The temporary rule at suspend and the Qube Settings example follow in their own sentence.

NB3. Ambiguous pronouns in the packet sentence. Accepted: "packets that only the ended rule allowed kept reaching the upstream qube for over three minutes after the wake-up"; the counts are in the table only.

NB4. Elapsed time against time awake. Accepted: "The qube gets no more network time than the user granted, because the timer counts only the time the system was awake, but it gets the rest after the deadline."

NB5. Clock explained once. Accepted: the cause sentence explains the clock; the change sentence says "Before the qubes resume, qubesd now saves the firewall of every qube that has a rule with an end time." The code skips dom0 and qubes that aren't local; neither has rules of its own in a normal setup, so the visible sentence keeps "every qube" and the diff shows the two checks.

NB6. One term, and no suggestion that the old timer is cancelled. Accepted in part: "net qube" everywhere (Neon and Carbon ask for the glossary term, which the commit message uses; GPT's "firewall qube" names the same role in this test). "schedules the next expiry"; the extra save by the old timer is in the last fold.

NB7. Drop the #999 clause and "no new expiry logic". Accepted in part. The visible #999 clause is gone; the unit-test fold says, from the earlier unit checks on #999's head, "So either PR can be merged first." The reuse is stated as a consequence: "so qubesd needs no new expiry logic".

NB8. "dom0 can't shorten that part". Accepted: "qubesd doesn't wait for that step, which was slow on this test system, and I didn't measure it on real hardware."

NB9. Fold labels by behaviour and environment. Accepted: fold titles name the package and the result; the earlier runs are labelled as the first form of the commit; the unit fold says what each arm is; the CI fold shows the 50 failures on both trees and doesn't call CI green.

NB10. Remaining limits from FACTS.md. Accepted: the last fold, "Other effects and limits", has the wall-clock step, the warning for a broken file in a halted qube and the old timer. The fold of the run with the change shows that the resume went on after that warning.

NB11. Provenance of the revised checks. Accepted. The checks of the final commit (tree `dbab1ff6`) are not in any published record, so their output is pasted in full in the unit fold and the fold says so; `main` links to the published run of the sibling record, which is the same container run (same start time and environment).

NB12. Size target. Accepted: no target.

NB13. Title, no issue, disclosure. Accepted: title `Drop expired firewall rules on resume [sec:low]` (checked with `--title`); no issue line; "Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5."; `Written with AI assistance.` last.

## ai-gateway/gemini/gemini-4-neon

B1. Attacker role. Accepted (see GPT NB2); `style-check` passes the security-grounds check.

B2. F2 excerpts. Accepted (see above). The left-out summary header lines are named in the fold, not cut silently.

B3. Sentence 1. Accepted (see GPT NB1).

B4. "three arms", "unit arms", "in that lab". Accepted: none of these in the visible text or the fold titles; "this test system" where the timing caveat needs it. The verbatim unit-test file keeps its `arm1`/`arm2`/`arm3` labels, which the fold explains in plain words.

B5. Verification and release status visible; repetition. Accepted. The results are told once, in the table (D1.3: one table of three rows); the grounds point to the observation in words ("for over three minutes after the wake-up") without repeating the numbers; release 4.3 and the cherry-pick are visible; no labelled clause chains.

B6. "dom0 can't shorten that part"; the FACTS caveats. Accepted (see GPT NB8 and NB10).

NB1. "firewall qube" against "net qube"; possessives. Accepted: "net qube" and "the QubesDB of the net qube".

NB2. Wording. Accepted: no "counts on"; short subjects; no semicolons; the change in present tense; "I didn't measure it on real hardware" as a full sentence. The #999 note is in the unit fold, written as `QubesOS/qubes-core-admin#999`.

NB3. Size reference. Accepted: no target.

NB4. Boilerplate in the plan; title; the first-form note. Accepted: PLAN.md's decision section gives this PR's reason against option A (the commit body opens with the event-loop timer, not the effect, and has no grounds or verification); the title was checked; the first form is named only in the fold of the earlier runs.

## ai-gateway/gemini/gemini-4-carbon

B1. Attacker role and boundary term. Accepted: "compromised", "net qube" and "dom0" are in the grounds; `style-check` passes.

B2. Internal vocabulary in prose and folds, including KSM, the lab host and the build tag. Accepted: the summary header lines with the lab name, "nested", KSM and the build tag are left out and named; the lab host name in the CI environment of the final commit is not pasted (the fold names the commit and tree instead); no `e2e-*` name in any pasted text. KSM appears once, in a timing sentence of the setup paragraph.

B3. Under-specified traces and the provenance of the CI counts. Accepted: each run fold has the complete watcher logs (QubesDB and nftables removal, the sleep, the rule list) and the summary with the packet counts; the final-tree checks are pasted, not attributed to the a66993cb record.

B4. 4.3 status hidden. Accepted (see GPT B3).

B5. Model line format. Accepted (see GPT NB13).

NB1. Sentence 1. Accepted (see GPT NB1). The rule is described as kept "after the rule has ended", which also covers rule B, whose end fell after the wake-up.

NB2. "net qube". Accepted.

NB3. Subjects, semicolons, imperative mood, possessives. Accepted: qubesd is the subject of the change sentence; no semicolons; one limitation pair (the 29.6 s step and the untested hardware) visible.

NB4. Repeated metrics; the 29.6 s figure. Accepted in part: 191.4 s appears once (in the table). The 29.6 s stays visible, because GPT B2 (blocking) asks for it next to the packets that passed; the slow resume of the test system is described in words.

NB5. Modals, first person, `text by`. Accepted in part: "I reproduced", "I ran", "I didn't measure". `text by` names only Claude Opus 5.5: this body is new text, and the commit message is part of the patch (Claude Fable 5.2).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Drop expired firewall rules on resume [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). INFO S3 and W7 read again and kept: "was suspended" and "is suspended" describe the system state, and "It does so" refers to the net qube in the previous main clause.
