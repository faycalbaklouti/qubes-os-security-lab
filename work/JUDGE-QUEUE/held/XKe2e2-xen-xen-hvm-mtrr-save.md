# held: XKe2e2-xen-xen-hvm-mtrr-save

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/XKe2e2-xen-xen-hvm-mtrr-save`.
Queue item: `JUDGE-QUEUE/items/XKe2e2-xen-xen-hvm-mtrr-save.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: not security. HVM save/restore keeps only the first variable-range MTRR and loses ranges 1-7 (queue note: "Functional bug, no security claim"). The effect stays inside the guest whose state is saved (AGENTS.md 5.1 step 3: "An effect that stays inside the domain that caused it ... is a bug").

Who wrote the patch: Not written by Fable 5.2. The kit lanes XK-e2e (Gemini 4 Carbon) and XK-e2e2 (Opus 5.5), both OpenCode sessions on 12 Dec, generated these kits with `git format-patch` from their branches (`XK-e2e2/mkkits.py`) and edited the commit messages (Fixes tags, `XK-e2e2/STATUS.md`); XK-rev (Gemini 4 Carbon) reviewed them. Its origin before the XK lanes was not traced.

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms. The December index's two "mtrr" hits are George Dunlap's unrelated "[PATCH v8 39/65] x86/mtrr: move the set_mtrr() rendezvous data off the stack".

Why held: non-security; also needs a Fable patch pass.

What would unblock it: Stays in the tracker under the user's stop on new non-security submissions (14 Dec ~10:15 UTC, "stop non security only"). It unblocks only if the user lifts that stop and Xen answers Jan's question (patches, bug reports without a patch, or neither); then a Fable 5.2 patch pass (or a plain report if Xen prefers that), the per-kit question from `XEN-VTD-REPLY-20261214/LESSONS-FOR-XEN-KITS.md`, Jan's new address, and a council round on the exact mail. LESSONS names it the first to turn into a plain bug report if Xen prefers reports.


## Verdict confirmed, stays held (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Not a security issue under Xen's policy: save and restore of an HVM guest corrupts only that guest's MTRRs; AGENTS.md 5.1 step 3: an effect that stays inside the domain that caused it is a bug. It stays held: the owner stopped new non-security submissions on
14 Dec, our reply to Jan Beulich (archive msg01030) promised not to send the other non-security Xen fixes, and
Xen takes no patches without a real person's Signed-off-by (msg01088). If the owner lifts the stop, it would go to
xen-devel as a bug report without a patch, never as this kit. Details: `XEN-KITS-PUBLIC/VERDICTS.md`.
