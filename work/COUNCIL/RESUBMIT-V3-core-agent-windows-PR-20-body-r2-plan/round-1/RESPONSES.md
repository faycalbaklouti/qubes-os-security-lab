# RESPONSES: RESUBMIT-V3-core-agent-windows-PR-20-body-r2-plan, round 1 (plan)

Author: Claude Opus 5.5 (claude-opus-5-5, lane RESUBMIT-V3-core-agent-windows). Critic: GPT 6.3 Astra. Result: blocking (5 points), answered below. The plan's result is reviewed in the prose round, which is round 1 of item RESUBMIT-V3-core-agent-windows-PR-20-body-r2.

## Blocking

1. Three competing proof-link instructions. **Accepted.** PLAN.md's hold-fix section now governs: there is one link, the published permalink at tracker commit `56781a77`, for both the page and the two screenshots. That page says "PR head tested: `5c563688...`", which is the approved head. PROOF_URL and `65c536021` are no longer used. **Rejected in part:** the critic also asks the linked page to carry the per-step models, including these new rounds. That record is in the queue item's `models` key with one key per step, and the orchestrator's note for this fix says "Don't publish model lists", so publishing it is the orchestrator's step, not this lane's. The item's notes say so.
2. Versions and test details in the visible grounds. **Accepted.** FACTS.md now keeps only the effect visible: requests naming `calc.exe` and `cmd.exe`, each ending in a NUL byte, started Calculator and a command prompt whose title starts with `Administrator:`. Qubes OS 4.3.2, Qubes Windows Tools 4.3.0 and the window title go to the testing fold.
3. Trace folds without the command. **Accepted.** Each fold now starts with the command from the test script (`pr20-mgmt.sh` line 8, `printf "$2" | ... qrexec-client-vm "$W" qubes.OpenURL`), written with role names as `printf "$payload" | qrexec-client-vm win11 qubes.OpenURL`. Each payload is on the log's `payload (printf format)` line below it.
4. Two claims beyond the evidence. **Accepted.** "accepts what a Linux qube accepts" is now "allows the same three schemes as `qubes.OpenURL` on Linux". `qubes-core-agent-linux/qubes-rpc/qubes.OpenURL` matches `http://*|https://*|ftp://*`, checked on the lab host's clone. "usually fails" is gone. Only the one recorded run stays, the `file:///` request without a NUL that failed with error 0x2 (proof page table).
5. A cut pass that leaves the shipped text unreviewed. **Accepted.** The lane appends the disclosure line to the writer's draft before the prose round, so the round reviews the complete body with the proof link and the screenshots. If a required fact has to be restored after the cuts, the result goes through round 2 of the -r2 item. style-check runs last, with the title unchanged.

## Non-blocking

- Keep the approved head, title, tag and body-only scope: **kept.**
- Keep the policy precondition visible: **kept** (FACTS.md, security grounds).
- Leave error constants and buffer mechanics to the diff: **partly accepted.** Exit code 87 is now F only. `ERROR_GEN_FAILURE` stays visible in one clause, because a failed open now returns an error instead of success, which is a behaviour change and the point omeg asked for. The NUL-termination cause stays as one sentence, because it explains why the attack request ends in a NUL byte. "A valid URL percent-encodes them" is deleted.
- Title-prefix wording for the command prompt: **accepted** ("a command prompt whose title starts with `Administrator:`"), with no inference about Calculator.
- Bold spoiler first, then three plain folds, caption of the after image: **kept.** The single-fold line in PLAN.md is marked superseded.
- Group the refused requests instead of listing them: **accepted** (local paths and `file:///` URLs, then two malformed https requests).
- Issue line and disclosure last, no cherry-pick claim, no history: **kept.**
- The unsupported claim about the reviewer's preference: **accepted.** The sentence is deleted, and PR #16 and PR #6 are named instead.
