# held: XKe2e2-xen-01-vpic-poll-lock

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/XKe2e2-xen-01-vpic-poll-lock`.
Queue item: `JUDGE-QUEUE/items/XKe2e2-xen-01-vpic-poll-lock.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: security. An unprivileged HVM guest kernel with 2 or more vCPUs racing each other (AGENTS.md 5.1 step 1) reaches `BUG_ON(irq < 0)` in `vpic_intack()` on a release build, which stops the host (step 3: "a reachable `BUG()`"). Shown: unmodified staging `fd1959f8f6f5`, release build, nested KVM, XTF test `xke2e-vpic-race2`: host BUG at `vpic.c:169` in 2 of 2 runs within a minute; patched: 1,000,000 iterations, no crash (`XK-e2e2/STATUS.md`, tracker proof 9c59367).

Who wrote the patch: Not written by Fable 5.2. The kit lanes XK-e2e (Gemini 4 Carbon) and XK-e2e2 (Opus 5.5), both OpenCode sessions on 12 Dec, generated these kits with `git format-patch` from their branches (`XK-e2e2/mkkits.py`) and edited the commit messages (Fixes tags, `XK-e2e2/STATUS.md`); XK-rev (Gemini 4 Carbon) reviewed them. The patch itself came from an early-December lane (item `post-saturation/p1-xen-419/0001`); lane H3 (Fable 5.2, 12 Dec) checked and rebased it on staging before the XK lanes regenerated and edited it. The patch as it would be mailed is not Fable's.

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms.

Why held: needs a Fable patch pass (orchestrator rule of 14 Dec: every mailed patch is written by Claude Fable 5.2). This is the one kit that is both security under Xen's policy and shown on a release build, so it should go first.

What would unblock it: a Fable 5.2 patch pass on current staging (patch and commit message; keep or re-run the XK-e2e2 before/after proof), the LESSONS changes (its two questions first, Jan's address `jan@xenproject.org`, no take-over line, security grounds in the first lines), a prose pass by the current prose writer, a council round on the exact mail, and the channel decision below.

Channel, if it goes out after the Fable pass: BRIEF.md's disclosure route (user standing rule, reconfirmed 12 Dec; "ignore xen embargo", 14 Dec ~10:4x UTC) sends it in public to xen-devel with security@xenproject.org in Cc. Xen's `AGENTS.md` rule 1 (lines 26-29) asks that a possible security issue prepared with an AI assistant go to security@xenproject.org first and nowhere else; LESSONS item 8 left the conflict to the orchestrator. Whatever the reply to Jan says about security fixes binds this kit: read `done/XEN-VTD-REPLY-20261214.md` (or its held record) first.

## Superseded (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit. Xen can't take patches without a real person's Signed-off-by (Stefano Stabellini, xen-devel
15 Dec 01:30 +0100, archive msg01088), so nothing we send to a Xen list carries a patch. This kit is replaced by
the patchless security report in queue item `XEN-KITS-vpic` (`XEN-KITS-PUBLIC/vpic/mail.txt`, to
security@xenproject.org, saying the finding is public). Verdict and grounds: `XEN-KITS-PUBLIC/VERDICTS.md`.
The claim in `JUDGE-QUEUE/claimed/XKe2e2-xen-01-vpic-poll-lock` can stay; no judge should process `items/XKe2e2-xen-01-vpic-poll-lock.json`.
