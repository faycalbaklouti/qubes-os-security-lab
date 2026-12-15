# held: XKe2e2-xen-03-gnttab-eperm

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/XKe2e2-xen-03-gnttab-eperm`.
Queue item: `JUDGE-QUEUE/items/XKe2e2-xen-03-gnttab-eperm.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: not security. The `-EPERM` case hits `ASSERT_UNREACHABLE()` in debug builds only; the release build returns `GNTST_bad_page` without a crash (shown live, `XK-e2e2/STATUS.md`). Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror): "A guest-reachable `ASSERT()` that only fires in a debug build falls here" (ordinary bug).

Who wrote the patch: Not written by Fable 5.2. The kit lanes XK-e2e (Gemini 4 Carbon) and XK-e2e2 (Opus 5.5), both OpenCode sessions on 12 Dec, generated these kits with `git format-patch` from their branches (`XK-e2e2/mkkits.py`) and edited the commit messages (Fixes tags, `XK-e2e2/STATUS.md`); XK-rev (Gemini 4 Carbon) reviewed them. The patch (item 11327-09) was checked earlier by lane H3 (Fable 5.2: "debug builds only").

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms.

Why held: non-security; also needs a Fable patch pass.

What would unblock it: Stays in the tracker under the user's stop on new non-security submissions (14 Dec ~10:15 UTC, "stop non security only"). It unblocks only if the user lifts that stop and Xen answers Jan's question (patches, bug reports without a patch, or neither); then a Fable 5.2 patch pass (or a plain report if Xen prefers that), the per-kit question from `XEN-VTD-REPLY-20261214/LESSONS-FOR-XEN-KITS.md`, Jan's new address, and a council round on the exact mail.


## Verdict confirmed, stays held (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Not a security issue under Xen's policy: the crash needs a debug build (ASSERT_UNREACHABLE() in get_paged_frame()); a release build returns GNTST_bad_page. Xen's AGENTS.md 5.1 step 1: "A guest-reachable ASSERT() that only fires in a debug build falls here" (ordinary bug). It stays held: the owner stopped new non-security submissions on
14 Dec, our reply to Jan Beulich (archive msg01030) promised not to send the other non-security Xen fixes, and
Xen takes no patches without a real person's Signed-off-by (msg01088). If the owner lifts the stop, it would go to
xen-devel as a bug report without a patch, never as this kit. Details: `XEN-KITS-PUBLIC/VERDICTS.md`.
