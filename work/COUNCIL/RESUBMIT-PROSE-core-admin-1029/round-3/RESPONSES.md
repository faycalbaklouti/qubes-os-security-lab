# RESPONSES, council RESUBMIT-PROSE-core-admin-1029, round 3 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (3 blocking) and ai-gateway/gemini/gemini-4-neon (4 blocking). ai-gateway/gemini/gemini-4-carbon timed out with an empty file (not done).

Body judged: sha256 5862d39a... Revised body: sha256 a1ac8bcc... (45,622 bytes).

## openai/gpt-6.3-astra

B1. "Only HVMs without a PV network driver are affected". Accepted: "The problem affects running HVMs that still use the emulated network card, and switches made while they run. The reports describe Windows guests."

B2. "the commands of the repository's CI jobs". Accepted: the fold is "Tests and lint in a Fedora 41 container, on this commit and on main", introduced with "I ran these commands on this commit and on `main` 54618967 with [the container script]."

B3. Complete traces of the unit and container checks. Accepted in part, rejected in part. The three unit arms are complete as recorded: the published `checks/unit-arms.txt` plus the complete per-arm failing-id files that the same script wrote, pasted below it; the fold says those per-arm files are not in the test record. The container runs: the fold says "The test record keeps the exit codes, the last lines and the failing ids of each run. The complete output of the test-suite runs wasn't kept." Publishing complete logs is rejected for this text, with the reason: this lane can't publish, the queue item has one proof slot (the published live record), and the one complete log of the same container run that was kept (for #1036) is 359 KB, more than five times the GitHub body limit, made of the tracebacks of the 50 failures the fold lists by id. The live runs, the decisive traces, are complete in the folds. SUMMARY.md lists republishing as an optional follow-up for the judge.

NB1. Sentence 1. Accepted: "A running HVM keeps sending traffic through its old net qube after the user switches its net qube, even to none, if it uses the emulated network card."

NB2. Attacker and effect together. Accepted: "a compromised HVM can keep sending its own traffic through the old net qube after the user moves it behind a VPN qube or cuts it off, while `qvm-prefs` shows the new setting."

NB3. Packet count and comparison. Accepted with Neon's denominator: "The guest sends one UDP packet per second, and after each switch the old net qube still received 19 of them in 20 seconds." The new net qube's zero count is in fold 1.

NB4. Which interface stays behind. Accepted: "Changing the net qube moves the interface of the guest but leaves the interface of the stubdomain, which backs the emulated card, connected to the old net qube."

NB5. Paused HVM. Accepted: "For a paused affected HVM, qubesd now refuses the switch at once instead of deferring it until the HVM resumes. I read this from the code."

NB6. Overloaded "change". Accepted: the user's action is a "switch" everywhere; "this change" names only the patch; "qubesd refused both switches of the affected HVM, and the change and the reset of `default_netvm`."

NB7. Restored package and MiniOS into folds. Accepted: the visible text keeps the backport, the proof link and one untested sentence ("I didn't run a paused HVM or a Windows guest."); the restored-package result is in fold 4; MiniOS is in fold 3.

NB8. Fold 4 summary. Accepted: "After 4.3.55-1 is installed again: every switch succeeds, and the traffic stays with the old net qube".

NB9. Keep both test folds. Agreed.

NB10. Trailer. Agreed, unchanged.

## ai-gateway/gemini/gemini-4-neon

B1. Unpublished per-arm failing ids. Rejected, with the reason. The brief for this text requires every claim to be "visible in the text or on the page it links". The complete per-arm lists are pasted verbatim in the fold, next to the published file they complete, and the fold says they are not in the test record, so nothing is attributed to a page that lacks it. They are the files that `arms.sh` writes for each arm (`failed-ids.txt`), not notes. Republishing the test record would change its permalink in all four PR texts; SUMMARY.md lists it as an optional follow-up.

B2. "Both changes", the W9 collision and the fold summaries. Accepted (see GPT NB6). Fold summaries now name the operations: "every switch succeeds"; "both switches and both default_netvm operations are refused, and the halted HVM still switches". The visible verification names the `default_netvm` change and reset.

B3. Paused HVM shown as fact. Accepted (see GPT NB5): marked as read from the code, and named in the visible untested sentence.

B4. Repetition, split verification, D0 faults. Accepted: sentence 1 and the grounds no longer repeat each other; the verification is one paragraph; the heavy subjects are gone ("a compromised HVM", "The problem"); "when the change happens" is now "switches made while they run"; the packet count has its rate; "so this is the stopgap" is now "Until that is fixed, qubesd refuses the switch ...".

NB1. "packet captures". Accepted: "the tcpdump output of every capture".

NB2. Script names in fold prose. Accepted in part: link text is descriptive ("the test script", "the run script"); the exact commands in code spans keep the script names, because the user's rules ask for exact commands.

NB3. xenstore wording, punctuation, subject. Accepted: "qubesd checks xenstore for a network interface of the stubdomain".

NB4. Precondition scope. Accepted (see GPT B1).

NB5. `current-testing` source. Accepted: "The test record says the package is 4.3.55-1 from `current-testing`. The run log shows `rpm -K` reporting its signature as OK."

NB6. `text by`. Agreed: the text is written only by Claude Opus 5.5; the line is checked again after the last round.

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Refuse netvm change while the stubdomain has a vif [sec:mid]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5).
