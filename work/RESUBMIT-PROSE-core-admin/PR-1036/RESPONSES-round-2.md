# RESPONSES, council RESUBMIT-PROSE-core-admin-1036, round 2 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5). Written 15 Dec 2026.

Result: incomplete. Only openai/gpt-6.3-astra returned a critique (4 blocking points). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon timed out after 900 s (empty file, or a routing line only), so the round counts as not done. GPT's points are answered here anyway, and the revised body goes to round 3.

Body judged: sha256 c0e6d93a... (40,140 characters). Revised body: sha256 f1a25231... (48,879 characters). The growth is one fold per earlier run, each with its command.

## openai/gpt-6.3-astra

B1. "at most for the time the rule had left" and "no more network time than the user granted" are contradicted by the run with the package installed again. Accepted; both claims are gone. That run shows it: the rule had 187.4 s left and left QubesDB 187.1 s after the wake-up, but the net qube removed it from nftables only 217.0 s after the wake-up, and the last packet passed at 214.9 s. The grounds now say: "qubesd counts the time of the rule only while the system is awake, so the rule can stay in effect past its deadline." The table has a column for the nftables removal, and fold 3 explains the 30 s gap in that run. The same bound is in the commit message ("at most the time the rule had left"). That message belongs to the shape-reviewed commit, which this lane doesn't change: out of scope here, recorded in SUMMARY.md and the queue item for the code lane, with this evidence.

B2. What dom0 shows. Accepted: "After the wake-up, `qvm-firewall list` in dom0 no longer shows the rule." The grounds no longer say dom0 shows the rule as ended.

B3. Evidence still incomplete. Accepted in part, rejected in part.
- Accepted: each run has its own fold with the recorded command, taken from the run's own record (the first line of each `L0.log`, and the chain scripts in the test record): `bash f1-run.sh f1-s3-stock-1 240 345 40 45 260 0`, `bash f1-run3.sh f1-s3-final ...`, `bash f1-run3.sh f1-s3-reverted2 ...`, `bash f1-plain.sh f1-plain-patched2 40 70`, `bash f1-plain.sh f1-plain-reverted 40 70`, `bash f1-run2.sh f1-s3-patched3 300 405 40 45 300 0`. Every fold has the complete event log, sleep record and watcher logs of its run, except the 82-rule run, whose three watcher logs list all 82 rules on every line (about 90 KB together): those are linked by name, as the size limit allows. The lost capture file of the first run is still disclosed. The left-out first three lines of each summary are named: they "name the run and the test system and list the packages, with internal names of the test setup", and each summary is linked whole.
- Rejected, with the reason: publishing the logs of the final-tree checks. This lane can't publish, and the queue item has one proof slot, which holds the published live record. The final-tree unit arms are pasted complete (the whole `arms.txt`); the container run is pasted as its exit codes and last lines, and the fold says "The complete output of the test-suite run isn't published." That complete log is 359 KB, more than five times the GitHub body limit, made of the tracebacks of the 50 failures the fold lists by id. SUMMARY.md lists publishing it as an optional follow-up for the judge.

B4. "I ran the same suspend" hides different conditions. Accepted: "I tested three suspends of about four minutes on Qubes OS 4.3.2 under KVM, with KSM on in the host, so the timing is what this test system showed. The runs with this change and with the package installed again used the same test system and the same rule lengths. The first run used a second instance of that system and a shorter rule." The first fold's command shows the 240 s rule.

NB1. Sentence 1. Accepted: "The net qube can keep allowing traffic after a temporary firewall rule ends, if the system suspends while the rule is active."

NB2. Actor and consequence together. Accepted: "Security grounds: after a temporary rule has ended, a compromised qube can send traffic through its net qube to destinations that its firewall rules block." The precondition and the Qube Settings example follow once, then the observed result.

NB3. The clock sentence. Accepted: "qubesd uses an event-loop timer to end temporary rules, and its clock stops during suspend."

NB4. "every qube" is broader than the patch; drop the conclusion. Accepted: "Before resuming the qubes, qubesd now saves the firewall of each local qube other than dom0 that has a rule with an end time." "so qubesd needs no new expiry logic" is gone.

NB5. "The second row isn't zero". Accepted: "With this change some packets still passed, because the net qube applied the update only 29.6 s after the wake-up." The table keeps the 0.9 s and adds the nftables column.

NB6. "capture files". Accepted: "The [test record] has the logs, the scripts and the capture files that survived."

NB7. Fold openings and "booked". Accepted: every fold opens with "I ran `<command>` ..."; "the sleep that the dom0 kernel recorded".

NB8. Rule B. Accepted: "Rule B remained usable until its end, 57 s after the wake-up. Its QubesDB entry disappeared on time, and nftables removed it 3.7 s later."

NB9. "So either PR can be merged first". Accepted: dropped; the fold states the tested revisions: "the test fails without the change on `main` e4f81ba1 and on the head of QubesOS/qubes-core-admin#999 (cbb0d313), and passes with it on both."

NB10. The wall-clock limit twice. Accepted: "This change handles only resume. It doesn't handle a clock correction while a rule is active."

NB11. Title, backport, disclosure. Agreed, unchanged.

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Drop expired firewall rules on resume [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). The first revised draft failed the security-grounds check ("can still send" is not one of its control verbs) and was 138,211 characters because of the 82-rule watcher logs; both are fixed.
