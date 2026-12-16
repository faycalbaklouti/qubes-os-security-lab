# Responses, plan round 1 (Claude Opus 5.5)

This plan round belongs to item RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396. Its rounds 1-3 are used, and the orchestrator granted round 4 for the prose (GRANT-ROUND-4 in that item's folder: "one round as --kind issue on the retitled [sec:mid] text with the security grounds first"), so the plan review runs under this separate item.

## Blocking
1. Proof README models row says "kept [bug:mid]": accepted in substance, fixed in the owner. The lane brief says the pipeline writes the "Models used for each step" table into the proof page from the queue item's `models` field before the pre-judge, and lanes must not write that list themselves. I update the `models` field (kind judgement: orchestrator decision [sec:mid]; review: this plan round and round 4), and the pipeline replaces the block.
2. "`split-ssh list` shows the same output either way": accepted. New wording "`split-ssh list` doesn't show which restrictions apply." The logs on the proof page (runA-shipped.log lines 44-48 and 84-87) show `split-ssh list` printing only the fingerprint and key name. The expiry difference stays in Actual behavior.
3. "Fedora vaults only": accepted. The proof README line now names the tested setup ("a Fedora-based vault with SELinux enforcing") as the precondition and doesn't exclude other templates; its Not covered section already says a Debian-based vault wasn't tested. In the body, the Debian sentences become "The options worked in a Debian 13 container without SELinux. A Debian-based vault wasn't tested."

## Non-blocking
- Short subject: accepted. "A compromised client qube can get signatures from keys held in the vault without the limits the user set for them." Policy permission follows in its own sentence, keeping agent access apart from per-key limits.
- Demonstrated results separately: accepted. Confirm-each-use key signed without a prompt, 30-second key signed 47 seconds after the service started, key limited to github.com signed arbitrary data. No login claim.
- Fold the symptom into the grounds: accepted. The old symptom sentence goes; the option file is named once in the precondition sentence and once in the cause sentence.
- W12 "start script's": accepted, "the read check in `start-agent`".
- Move the cause and PR to Additional information: rejected. The round-2 and round-3 readers read that paragraph in Brief summary without a point against it, and the maintainers' steer (ben, 12 Dec) is that the issue points to the PR early. The grounds now come first, so the effect is still before the mechanism.
- Title and priority: accepted, title `split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]`. QubesOS/qubes-app-linux-split-ssh#3 moves to [sec:mid] in its own lane (orchestrator decision); noted in the item.
- Reproducer, workaround, trace placement: accepted, unchanged.
- Proof publication and disclosure: accepted. The full folder is copied; the body uses PROOF_URL; the disclosure sentence stays last.
- Evidence for preference: accepted. ISSUES.md §§4, 7 and core-admin#905 (no repetition) added as the evidence for B; D4.9 is recorded as the user's rule, not a maintainer preference.
- Round 4 exception: recorded above and in PLAN.md. D6 runs on the final title, body and proof README.

Choice: B with these corrections.
