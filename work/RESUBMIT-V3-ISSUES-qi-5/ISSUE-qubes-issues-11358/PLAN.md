# Plan: title and body of QubesOS/qubes-issues#11358

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Body written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports filed with the same template (#11298, #11250, #10819). Prose round 1 (GPT 6.3 Astra) came back clean. This plan answers the pre-judge's hold of 16 Dec: the record had no PLAN.md, and no council round saw the new title.

## Problem
The live issue is tagged `[bug:mid]`. The cross-family kind review (R/SEC-KIND-XFAM/final/QubesOS-qubes-issues-11358.json) confirmed `[sec:low]`: an untrusted backup restored in paranoid mode leaves a restore-only tag on a restored qube, and that tag grants dom0 Admin API calls. So the title tag changes, and the body has to open with the four security grounds (D4.1, D4.9). The fixes QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-core-admin#1032 are open.

## Title options (tag `[sec:low]` in all)
A. Keep the live wording and change only the tag: "Paranoid backup restore can leave backup-restore-mgmt on a restored qube" (72 characters before the tag).
B. "Paranoid restore can leave backup-restore-mgmt on a restored qube" (65 characters).
C. "Paranoid backup restore leaves restored qubes with Admin API rights" (67 characters). It names the effect behind the tag.

Trade-offs: A keeps what maintainers have seen and changes only the tag, but it is 2 characters over the guide. B fits the guide and keeps the tag name a user can see with `qvm-tags`, but it drops "backup". C states the security effect in the title, as the user asked ("the title hints at it where it fits"), but "Admin API rights" is broader than what was shown: only admin.vm.List ran, and the policy also grants admin.vm.Create.*.

## Body options
D. Keep the round-1 body as queued: the Brief summary opens with the four grounds (attacker who controls the backup contents, the dom0 Admin API rights reserved for the restore disposable, `--paranoid-mode` off by default, shown on bare-metal 4.3.2 with the stock client), then the steps, a one-line Expected and Actual, and the cause, two fixes, workaround and proof as points, with one fold for the decisive lines.
E. Shorten it to a pointer to #543, with the grounds in one sentence.

Trade-offs: E is shorter, but a `sec` issue needs all four grounds in its lead (the user, 14 Dec, about #11412, which is the companion issue), and two PRs fix two sides. D names both PRs in one line each.

## Maintainers' preference
- Title: A. The symptom wording is the one maintainers have already seen, and the change that matters is the tag, which they label from. ISSUES.md s. 3 sets the 70-character guide, and A is 2 over. If the critic prefers the guide, B is the fallback. C claims more than was shown (SECURITY-WRITING: "can" only for what was shown).
- Body: D. Description skill D4.1 (an issue opens its Brief summary with the grounds), D4.9 (a kind change edits the body too) and D3.7.

## This issue
- There are no comments, so no sentence is quoted anywhere.
- Release gate (not a text decision): the issue and its fix must share the tag. #543 is still `[bug:mid]`, and its retitle item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 is held for a tracker fix that hasn't landed yet. That is the orchestrator's call, and the item's notes say so.

## Choice
Title A and body D, unless the plan round decides otherwise. Next: a prose round on the exact title and body.

After the plan round (round 2, GPT 6.3 Astra, choice A and a revised D): the title stays A. The mechanism sentences moved out of the grounds into Additional information, with permalinks for `finalize_tags()` and `clear_old_tags()`. The patched-result claim was left to #543 and the proof page, and "The same code is on main" was removed. The release gate with #543 goes to the orchestrator. Every answer is in round-2/RESPONSES.md. Round 3 is a prose round on the exact title and body, the last allowed.

Round 3 (prose, GPT 6.3 Astra) ended blocking only because the title was read alone (2 points, a setup mistake). The body reader was clean. Candidate: body.r4-candidate.md (the council's cuts, one reverted for W11). Held for the orchestrator: round 4 needs GRANT-ROUND-4, and the release gate with #543 is still open.
