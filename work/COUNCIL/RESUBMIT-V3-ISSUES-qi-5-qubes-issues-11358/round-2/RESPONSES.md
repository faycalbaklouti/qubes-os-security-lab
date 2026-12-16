# Round 2 (plan) responses: QubesOS/qubes-issues#11358

Author: anthropic/claude-opus-5-5. Critic: GPT 6.3 Astra.

## Blocking
1. The grounds are interrupted by mechanism sentences. Accepted. "The backup lists each qube's tags." and the policy sentence moved to Additional information (the cause point and a new policy point). The lead is now: the effect, the opt-in precondition, what was shown ("kept the `backup-restore-mgmt` tag", naming the tag because its earlier mention moved), and "The test showed no other effect."
2. The patched result is claimed without a fold. Accepted with the critic's second option. The fix point now says only what #543 does. The patched run stays on the proof page and in #543.
3. Release gate (the tag of #543). Not a text change, so this point is passed to the orchestrator. The text of this issue is complete. #1032 already carries [sec:low] (pre-judge check 11). #543 is still [bug:mid], and its retitle item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 is held for a tracker fix of its proof README's "Not covered" line. That fix hadn't landed at tracker HEAD 590a2b0f (16 Dec 03:41 UTC). The item's notes ask the judge to release both together.

## Non-blocking
- Title A. Kept, as the critic chose: "Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]".
- Keep [sec:low] and the limits. Kept. No QSB prediction.
- "The same code is on main". Accepted: removed. The proof page names no main revision.
- Attacker subject (S2). Kept.
- "No other effect was shown". Accepted: "The test showed no other effect."
- Semicolon in the steps lead. Accepted: two sentences.
- Expected too broad ("backup-restore-*"). Accepted: narrowed to the `backup-restore-mgmt` tag. The checker then flagged three identifiers in one sentence (W11), so Expected is two short sentences.
- Backticks for identifiers. Accepted for `admin.vm.List`, `admin.vm.tag.Set`, `backup-restore-in-progress`, `backup-restore-*` and the policy file.
- Cause without a permalink, and the lifetime claim. Accepted. The cause links `finalize_tags()` at v4.3.36 (https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/dispvm.py#L244-L260). The lifetime claim stays, linked to `clear_old_tags()`, which discards the tag when the next restore starts (https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/dispvm.py#L162-L167).
- Two "Fix:" points. Accepted: "Fix in the client:" and "Fix in qubesd:".
- Workaround marked untested. Kept.
- Headings, fold, disclosure and proof page. Kept. The proof page at 1ecbd45d lists the models for each step.
- Check the live body before applying. This is for the judge, and it is in the item's notes.

## Result
Body revised as above, title unchanged from the queued one. Round 3 is a prose round on the exact title.txt and body.md.
