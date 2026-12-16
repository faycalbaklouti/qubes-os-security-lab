# RESPONSES: RESUBMIT-V3-core-admin-PR-1000-rules-body-plan round 2 (critic GPT 6.3 Astra)

Author: Claude Opus 5.5.

## Blocking

1. Commands missing, before and after in one fold. Fixed: FACTS.md now has four plain folds, before and after separate, each with the recorded commands (from scripts/s1000.sh with its variables filled in from the script: `systemctl restart qubesd`, `qvm-firewall test-named list`, `qvm-start test-named`, `qubesdb-multiread` in the firewall qube, the backup/restore lines, `./run-tests`, pylint/mypy/black) and the decisive output from the logs. Left-out lines are marked `...`; no command is invented. The `fwxml` check is named as the script's own function, with what it checks.
2. CI explanation outside the bold fold. Fixed: the CI fold holds only the command and its output; the explanation (same 50 storage and pool tests, why they fail, local run in the test container, not the upstream pipeline) is in the bold fold.
3. Two orders and post-review changes. Fixed: PLAN.md is rewritten with one sequence; the permalink and disclosure go in before the cut-only round, and a restored fact or a substantive fix goes back for review before queueing.

## Non-blocking

- Superseded example in PLAN.md: removed with the rewrite.
- One term: FACTS.md now asks for "firewall qube" throughout for the enforcing role.
- Cause wording: taken ("the disposable never saves the cloned rules"); the reason for the conditional save stays.
- Limit: taken ("Reapply any non-default rules to existing disposables without a saved `firewall.xml`.").
- Live vs equivalence: split as suggested ("The live test used the earlier comparison. The new unit test covers the current comparison.").
- CI wording: taken, and it now says the commands ran locally in the test container, not the upstream pipeline.
- Evidence placement: normal use, signed control, hardware limit and the untested running disposable are all in the bold fold.
- Scope and attribution: unchanged tree, title, issue line right before the disclosure sentence, writer checked against writer.log.
