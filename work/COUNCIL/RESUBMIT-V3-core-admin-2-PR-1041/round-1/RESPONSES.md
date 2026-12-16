# RESPONSES, plan round 1 (QubesOS/qubes-core-admin#1041)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-2). Critic: GPT 6.3 Astra, the only valid critique. Its choice: "A with a constrained version of 1". Adopted.

## BLOCKING

1. D3.8 still protects the quoted text, so keep ben's quoted wording and change only the obsolete security claim.
   Accepted. FACTS.md now has a "Quoted text to keep" section: the paragraphs ben quoted in review 6355605085, verbatim. Two sentences change: "Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change." becomes the sentence already used in the #11418 issue edit ("The qrexec policy already uses the updated tags for calls from the old system."), and "The test showed no Tor bypass, IP address leak or code execution." is dropped (D4.9). The verification paragraph ben quoted moves unchanged into the bold Testing and verification spoiler (D2.6, marmarek 15 Dec). DECISION.md records this narrower exception.
2. The open limitation must be visible: a later `pre-set` handler can still refuse the change after `active_template` was set.
   Accepted. FACTS.md asks for that one visible sentence, with no alternative design in the body.
3. Separate plain folds per run, with the active-template observation and exact commands.
   Accepted with one limit. There are three plain folds below the spoiler: stock, this commit, and unit tests and lint. The stock and patched folds include `qvm-prefs anon-whonix active_template` and `qubesdb-read /qubes-base-template` (both print `whonix-workstation-18`, so the qube still runs its old template). The reverted run is line for line the stock run apart from labels and timestamps (proof README, compare-arms.sh), so it gets one sentence in the spoiler and no third copy of the same lines. The normal-use checks get one sentence plus the proof table link. The brief's "decisive lines only" rule and the 3-to-5-sentence spoiler set this limit.
4. The proof permalink still leads with "a compromised qube".
   Accepted. A corrected copy of the proof folder is in proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags/. It changes the same sentence as the issue edit, adds the "isn't a security issue" sentence from #11418, removes the old `Models used:` line (the pipeline writes the per-step table from the item's models field), and ends with the one-sentence disclosure. The body links it as PROOF_URL, so the publisher points it at the corrected commit.
5. The full-suite wording: nine of the failures and errors are existing test directories, and "2 failed / 42 passed" hides which checkout failed.
   Accepted. FACTS.md now says "Both full runs had the same 14 failures and 36 errors in storage pool tests" and lists the four unit checkouts separately.

## NON-BLOCKING

1. "The fix ben favours lives in the extensions": overstated. Accepted. The wording in DECISION.md and PLAN.md is now "we proposed deferring the tag update in the extensions". The body doesn't mention it.
2. "No core-admin variant does": overstated. Accepted. Now "the core-admin alternatives we considered".
3. Keep the existing symptom-first opening. Accepted: it is the quoted paragraph.
4. Wording "tag-based qrexec policy uses the new tags while the qube still runs its old template"; use "app qube" and "named disposable". Accepted for FACTS.md. The quoted sentences keep their wording.
5. Remove the 120-word ceiling. Accepted.
6. Retaining the helper and fixture: no action, because the code is unchanged.
7. Record C4.7 (tests in their own commit) as outstanding, and split the tests on any substantive revision. Accepted: recorded in DECISION.md and SUMMARY.md.
8. Keep the title, the Fixes line and the final disclosure, and check the live PR before editing. Accepted. These are in the queue item notes for the judge.
