# Responses to council round 9 (incomplete): EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: incomplete (1 valid critique, 0 blocking points). openai/gpt-6.3-astra: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon both returned empty answers. Both routes answered a test request at about 14:35 UTC. The round doesn't count, and round 9 runs again on the revised advisory. The texts this round saw are kept as `advisory-round-9-incomplete.md` and `contact-request-round-9-incomplete.md`. The contact request is unchanged.

## openai/gpt-6.3-astra

1. Title and `[sec:mid]`. Kept.
2. Opening, attacker and impact. Kept.
3. Releases and patch counts. Kept.
4. W1/S6, "... service is on, that is, when its qubesdb key is 1". Fixed with the critic's two sentences: "The template starts its update check only when the `qubes-update-check` service is on. The agent checks for a value of 1 in qubesdb (rc script, starter)." Both linked tests compare the qubesdb value with 1 (rc script lines 12-14, starter line 23). The sentence after them now says "dom0 turns the service on by default", so its pronoun doesn't reach past the new sentence.
5. Notification and GUI claims. Kept.
6. Table and static programs. Kept.
7. W4/T7, "Drop 2 rebuilt `qubes-set-monitor-layout`" credits a build to a hash comparison. Fixed with the critic's wording in the advisory: "The drop 2 copy of `qubes-set-monitor-layout` differs from drop 1 but still has the old bound." The index says the same in three places ("differs from the drop 1 file", "the drop 2 `qubes-set-monitor-layout`", and the static section). The logs show only two different hashes, `ff659b9c...` for drop 1 (`second-run-02-file-comparison.log` line 36) and `644381f7...` for drop 2 (`drop2-static-checks.log` line 200). No build record is in the folder.
8. "update the template after its first boot finishes". Declined. The exit-24 failure on the proof page happens while `reorder_kernel` runs. OpenBSD's `/etc/rc` starts `reorder_kernel` at every boot, not only the first (line 708 at `455d0c23`, with no condition). So "after its first boot finishes" wouldn't describe the condition. That failure has its own row on the proof page, and this sentence only suggests that the guide ask testers to update.
9. X updates and the guide. Kept.
10. Evidence placement. Kept.
11. Proof publication. Kept; POSTING.md item 1.
12. Contact request. Kept unchanged.
13. Disclosure and remaining D0 checks. Kept.
14. Repository precedent. Agreed; no change.

Choice (one private advisory; while reporting stays off, only the contact request): kept.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (line 69 and the `Models used:` line).
