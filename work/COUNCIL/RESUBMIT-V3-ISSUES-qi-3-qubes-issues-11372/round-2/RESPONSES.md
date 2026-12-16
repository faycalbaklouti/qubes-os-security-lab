# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372, round 2 (prose)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test). Result: clean, 0 open reader points.
Written 16 Dec 2026 after the pre-judge hold, from the round's cut list and a diff of this round's cut text against the queued body.

## Cuts (6 applied by the tool)

1. REPLACE "Untrusted code running in a disposable ..." WITH "Untrusted code in a disposable ..." - rejected, "running" restored. Reason: the first ground is what the attacker controls, which is code running inside the disposable (not a file sitting there); D4.1 asks for it in the first sentence, and `style-check` FAILed its security-grounds check on the cut text.
2. REPLACE "sys-firewall still enforces the old rules for those preloads" WITH "sys-firewall still applies the old rules to them" - accepted.
3. REPLACE "I reproduced this on Qubes OS 4.3.2: after I cut ..." WITH "On Qubes OS 4.3.2, after I cut ..." - rejected, "I reproduced this on Qubes OS 4.3.2:" restored. Reason: the fourth ground (what was shown, on what) must read as a demonstration, not as a setting (D4.1; D0 T1 also puts the point before a frame like "On Qubes OS 4.3.2,"); `style-check` FAILed security-grounds on the cut text.
4. REPLACE "Run this three times, with a host outside Qubes:" WITH "Run this three times:" - accepted; the command itself still names `<host outside Qubes>`, so no step was lost.
5. REPLACE the `is_preload_outdated()` sentence - accepted.
6. REPLACE "compares both and refreshes ..." WITH "checks both and refreshes ..." - accepted.

## Reader

The reader restated the lead (preloads keep network access and old tags after the template's rules change) and the impact with no open point. Nothing to answer.

## Changes after this round, not from the council

- The proof permalink of the "live run with the fix" link moved from tracker commit 746360e1 to fa54e8ba. The pipeline's models step did this when it added the per-step model list to the same proof page; the page path and content are otherwise the same. No prose changed.

## Outcome

The queued body is this round's cut text with the two restorations above (points 1 and 3) and the permalink update. It is queued unchanged from the held item.
