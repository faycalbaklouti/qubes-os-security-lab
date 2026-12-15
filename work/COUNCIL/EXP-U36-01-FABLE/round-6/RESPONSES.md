# Responses to council round 6 (arbiter round, prose), EXP-U36-01-FABLE

Result: clean, with 2 valid critiques and 0 blocking points. GPT 6.3 Astra said "ready after the non-blocking changes", and Gemini 4 Neon said "ready". Gemini 4 Carbon timed out after 900 s, so it isn't counted or credited. Both valid critiques found all three round-4 blocking points resolved, and both keep option A and `[sec:low]`.

The texts below changed after this round took its inputs (13:37:43Z), so round 7 checks the exact final bytes. The tree is unchanged (38f107f4). The commit message has been unchanged since round 4 (head 539b9d40). `git diff --shortstat fb2b66d8` is still 3 files changed, 39 insertions(+), 6 deletions(-).

## GPT 6.3 Astra

1 to 3. The round-4 points are resolved. No change.
4. Issue structure: kept. "Add the PR link once available": no issue edit is planned. The PR's `Fixes QubesOS/qubes-issues#N` line makes GitHub list the PR in the issue's timeline and Development section, so an edit would only repeat that link. A judge can still add it with an issue-edit item if a maintainer asks.
5. The openings went beyond the first change. Fixed in the issue, the PR and the proof README: "The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template." C2b in the stock log shows that a second switch keeps the tags of the template in use.
6. PR verification sentence. Fixed: "Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset."
7. The "After" fold, section E. Fixed: "In E, a running disposable with `auto_cleanup` enabled still refuses the change."
8. The "After" fold, the repeat of section G. Fixed: "I repeated section G with this commit. The two shutdowns took 12 s and 8 s ([log](...))."
9 to 11. Evidence, code ownership and tests: kept, no change.

## Gemini 4 Neon

1. The pronoun shift (W7) in "I reproduced it ... Right after it was switched ...". Fixed in the issue, the PR and the proof README: "Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations."
2. "Both helpers" had no antecedent (W7). Fixed in the issue fold, the PR "Before" fold and the proof README: "The policy evaluator and the event listener are defined at the top of [the script](...)."
3. The heavy subject (S2) in the PR's fourth paragraph. Fixed under GPT 6: the subject is now "Switching to a Whonix-Workstation template and back".
4. The thin size margin. Recorded in the PR queue item. post_apply sends the exact bytes, with LF line endings, through the API. After `finalize.sh`, the body is about 64,700 characters, so a later body edit must stay under 65,536 or cut the reverted trace to a marked excerpt with a link.
