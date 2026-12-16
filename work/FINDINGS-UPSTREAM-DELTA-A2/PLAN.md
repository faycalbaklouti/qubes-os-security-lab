# Plan: publish the 14 December upstream-delta audit in the tracker

Problem: the audit of the upstream commits of 12 to 14 December found two reliability bugs, both confirmed live by a second lane, and neither was posted (one was fixed upstream minutes before our note was judged, the other is held as non-security). The proofs and the audit record are not in the public tracker yet, and the user asked for every finding to be published there.

What the reader needs first, per page:

- Proof README for qubes-core-admin#810: what a guest reboot does on main (dead domain, qube shown as Halted, no restart), then the fix state on main today, then why it is not a security issue, then the three arms, the regression checks and what was not tested.
- Proof README for qubes-core-vchan-xen#48: the gap in the death watch and what a misbehaving qube can cause (its own helper stuck, its dead domain left), why that is not security, the three arms, the other checks, the limits.
- Audit notes page: what was audited, how, a table of every finding with its verdict and where it went, what was checked and found clean, the effect on our open PRs, and the claims that didn't hold up.

Options for the proof folders:

A. Rewrite the verification lane's two READMEs from the raw logs (the lane ran on Gemini, which may not write user-facing pages), keep its logs byte for byte apart from the lab names, and add its scripts, test programs and the patches it tested, labelled as test material that was never submitted.
B. Publish only the logs with a short README and leave the patches out.
C. Publish the verification lane's READMEs as they are.

Trade-offs: C breaks the rule that Gemini writes no user-facing page and would carry two claims the logs don't support (a stubdom compile check that was never saved, and an ASan build that didn't link). B drops the one artefact a reader needs to repeat the patched arm. A costs a rewrite but gives a page that matches the logs line by line. A is the choice.

Options for the audit page: one page under docs/audits/ in the form of the existing audit pages (results table, what was audited, how, findings, checked and clean, claims that didn't hold up), with the 11352 reply mentioned in one line because its proof and page already exist.

Maintainers' preference: not applicable, nothing is sent upstream. The tracker's own convention (docs/audits/exp-11352-order-2026-12-14.md, proofs/QubesOS__qubes-manager__488-v3/README.md) sets the shape: a plain lead, tables for results, a per-step model table at the end.

Council: one prose round on the combined diff, as the task prescribes; a plan round is skipped because no option here changes what is sent to anyone.

Decision: A, with the audit page as described.

Addendum (Claude Opus 5.5, refusal fallback after Fable 5.1 was stopped by its provider's content filter at about 18:48 UTC on 16 December):

- A fourth page: proof folder `proofs/QubesOS__qubes-core-admin__upstream-delta-2026-12-14/` for the audit-wide checks (commit list, unit tests, merge checks, release4.3 comparison). The audit page linked the lane-named `work/UPSTREAM-DELTA-REVIEW-20261214/` folder for that evidence, which the style check refuses (run ID) and which is working material that can change. The brief asks for one proof folder per tested claim, and the published audit pages link proofs/ only (precedent: `proofs/QubesOS__qubes-issues__11369-recheck`). Options considered: link `work/README.md` only (the reader can't find the files, two hops), or drop the evidence (claims become unverifiable). The proof folder wins.
- The one-line #11352 mention is dropped from the audit page: that reply belongs to another audit, its proof folder and page are already published, and on this page it raises the question why it is there. The skip is recorded in SUMMARY.md.
- Corrections against the logs: the #810 page said marmarek's fix came half an hour after our runs (his report was at 11:38 UTC, before them); the pages said the vchan bug showed on all four blocking calls (three stayed blocked, write did not); the unit-test sentence leaves the container versions to the checks page, where `build-img.log` shows them, and drops the claim about "8 new upstream tests" that no log shows directly (the logs show 8 more passes).
