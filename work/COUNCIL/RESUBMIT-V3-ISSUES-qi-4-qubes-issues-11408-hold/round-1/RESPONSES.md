# Responses, plan round 1 (GPT 6.3 Astra)

B1 proof table: Rejected, with the reason: the orchestrator's resume note (16 Dec, step 2) says this lane must not publish the proof page or a model list; the pipeline writes the 'Models used for each step' table from the item's `models` field, points the body's proof link at that commit, and the pre-judge checks the page at the new permalink before anything is posted. What this lane owns is a complete, transcript-based `models` record, one key per step, with original runs, the 16 Dec re-run, this council and fallbacks kept apart; that is done in the item. The item notes ask the pre-judge to check the generated table against that record.
N1 wording of the workaround clause: accepted. New text: "On the fixed install, dom0 denied the keyboard request under this rule (`... denied by policy /etc/qubes/policy.d/50-config-input.policy:2`). Changing the rule alone wasn't tested." It names the rule that decided, and says that no run changed only the rule.
N2 kernel option: accepted; nothing about the kernel option is added.
N3-N5: kept as is; the body already says the test didn't type keys into a dom0 window, and it has one fold with the stock lines. The patched denial goes into the workaround line, not a second fold.
N6: the length figure is dropped as a reason; disclosure precedent is qubes-desktop-linux-manager#338.
N7 allow factual corrections: accepted; round 2 may run up to the three-round limit.
Choice: B with the wording above, then round 2 (prose) on body.md.
