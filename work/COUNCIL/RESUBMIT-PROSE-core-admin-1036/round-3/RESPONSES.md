# RESPONSES, council RESUBMIT-PROSE-core-admin-1036, round 3 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Written 15 Dec 2026.

Result: incomplete. Only openai/gpt-6.3-astra returned a critique (3 blocking). ai-gateway/gemini/gemini-4-neon (empty file) and ai-gateway/gemini/gemini-4-carbon (routing line only) timed out, so the round counts as not done. GPT's points are answered here, and the revised body goes to round 4. Revised body: sha256 d5978401...

## New evidence for the complete logs

On 15 Dec 2026 I ran the unit arms and the container run again, on the exact commit e5cb6ef3 (tree dbab1ff6) and on its parent `e4f81ba1`, with the published `arms.sh` and `ci-run.sh` and the same Fedora 41 image (id 904d8678). The container comparison now uses the parent of the commit instead of `main` 54618967. Every log is kept: the complete `tests.log` of each unit run, and the complete `tests.log`, `pylint.log`, `mypy.log` and `black.log` of both container runs, with versions, exit codes, failing ids and environment. They are in `proof-for-publish/QubesOS__qubes-core-admin__1036-checks/` in this lane dir (its README is passed to this round as context). The queue item names that folder as its proof, so the publisher puts it in the tracker and replaces `PROOF_URL` and `PROOF_BASE` in the body with its permalinks. The live test record stays linked by its existing permalink. Both container runs have 19 failed and 36 erroring tests, with byte-identical id lists; five of them passed in the earlier run of the same image on another host, which the fold says and links.

## openai/gpt-6.3-astra

B1. Final-tree logs. Accepted and fixed with the new evidence above. The unit test and the container run now have separate folds, and both link every complete log.

B2. "the same rule lengths". Accepted: "For the runs with this change and with the package installed again, I requested the same rule lengths on the same test system." The recorded end times (404 s and 405 s for rule B) stay visible in the two summaries.

B3. Title of fold 3. Accepted: "Unmodified 4.3.53-1 installed again: the rule leaves QubesDB 187.1 s and nftables 217.0 s after the wake-up".

NB1. Lead. The opening stays what the user sees, as the brief for this text asks: "The net qube can keep allowing traffic after a temporary firewall rule ends, if the system suspends while the rule is active. After the wake-up, `qvm-firewall list` in dom0 no longer shows the rule." The grounds no longer repeat the suspend condition in the same sentence: "Security grounds: after the rule ends, a compromised qube can send traffic through its net qube to destinations that its firewall rules block."

NB2. The condition. Accepted: "This needs such a rule to be active when the system suspends. Qube Settings adds one for "Allow full access for N min", and no other setting needs to change."

NB3. "qubesd counts the time of the rule only while the system is awake". Accepted: deleted. The mechanism paragraph explains it: "qubesd ends temporary rules with an event-loop timer, and the clock of that timer stops during suspend."

NB4. Which qubes. Accepted: "Before resuming the qubes, qubesd now saves the firewall of each local qube with expiring rules, except dom0."

NB5. Verification introductions and table. Accepted in part. The grounds keep one observed sentence, because the security-grounds check needs what was shown in the first lines. The table headings now carry "after the wake-up", so the cells hold only the measurements; the residual packets stay visible.

NB6. The update delay. Accepted: "qubesd doesn't wait for the net qube to apply the update. I didn't measure this delay on real hardware."

NB7. "capture files that survived". Accepted: "The [test record](...) has the scripts, the logs and the available packet captures". The missing first capture stays explained in fold 1.

NB8. The first form of the commit. Accepted: fold 4 explains it once and names the parts that were the same ("Its check for rules with an end time and its call to `vm.firewall.save()` were the same."); fold 6 says "It used the same first form of the commit as the run without a suspend above." "it made the same two calls" is gone.

NB9. Split fold 7. Accepted: "Unit test" and "Tests and lint in a Fedora 41 container, on this commit and on its parent". The earlier checks with #999 (cbb0d313) stay a separate paragraph in the unit fold.

NB10. The halted-qube warning. Accepted: "so qubesd logs a warning on each resume if a halted qube has a broken firewall file."

NB11. Disclosure and title. Agreed, unchanged.

NB12. The commit message still says "at most the time the rule had left". Agreed that the run with the package installed again contradicts it. The commit is the shape-reviewed tree of the code lane, which this lane doesn't change, so SUMMARY.md and the queue item record it for the code lane, with the numbers (QubesDB 187.1 s, nftables 217.0 s, last packet 214.9 s after the wake-up).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Drop expired firewall rules on resume [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). A first revision failed the security-grounds check ("can then send" is not one of its control verbs) and was fixed.
