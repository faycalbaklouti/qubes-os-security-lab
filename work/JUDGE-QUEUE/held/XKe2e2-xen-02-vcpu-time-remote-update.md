# held: XKe2e2-xen-02-vcpu-time-remote-update

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/XKe2e2-xen-02-vcpu-time-remote-update`.
Queue item: `JUDGE-QUEUE/items/XKe2e2-xen-02-vcpu-time-remote-update.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: not a verified security fix. The fatal page fault in `update_secondary_system_time()` (via `compat_vcpu_op`, 2 of 2 runs, hvm32) appeared only in debug builds, and AGENTS.md 5.1 step 1 excludes builds with `DEBUG` Kconfig options (not security supported). Release builds showed no late write (`XK-e2e2/STATUS.md`: "Release builds: no late write seen"). The release-build effect the kit names (a write into a page after its references were dropped) was neither shown nor ruled out; AGENTS.md 5.1 would treat a case that can't be ruled out as a possible security issue for reporting, but nothing on a security-supported build was demonstrated.

Who wrote the patch: Not written by Fable 5.2. The kit lanes XK-e2e (Gemini 4 Carbon) and XK-e2e2 (Opus 5.5), both OpenCode sessions on 12 Dec, generated these kits with `git format-patch` from their branches (`XK-e2e2/mkkits.py`) and edited the commit messages (Fixes tags, `XK-e2e2/STATUS.md`); XK-rev (Gemini 4 Carbon) reviewed them. The patch (item 11327-02) was checked and rebased earlier by lane H3 (Fable 5.2), whose verdict was "stale write, wider effect not shown".

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms.

Why held: security impact not demonstrated on a security-supported build, so it can't go as a security fix and falls under the stop on non-security submissions; it also needs a Fable patch pass.

What would unblock it: release-build evidence of the stale write landing after the page's references are dropped (then it becomes a security kit: Fable patch pass, the LESSONS question and wording, council, and the channel rule in `done/XEN-VTD-REPLY-20261214.md`). Without that: Stays in the tracker under the user's stop on new non-security submissions (14 Dec ~10:15 UTC, "stop non security only"). It unblocks only if the user lifts that stop and Xen answers Jan's question (patches, bug reports without a patch, or neither); then a Fable 5.2 patch pass (or a plain report if Xen prefers that), the per-kit question from `XEN-VTD-REPLY-20261214/LESSONS-FOR-XEN-KITS.md`, Jan's new address, and a council round on the exact mail.

## Superseded: Xen published this bug as XSA-552 (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit or any report on it. Xen published this race as XSA-552 v1 on 15 December 2026 at 19:21 UTC
("x86: race between update and replacement of a vCPU's time area", xen-devel archive msg01167), with the fix in
xen.git staging commits 0f55dac2b9 and 63ff34b475. The patchless report `XEN-KITS-PUBLIC/vcpu-time/mail.txt` is
withdrawn and has no queue item (`XEN-KITS-PUBLIC/vcpu-time/WITHDRAWN.md`). Verdict and grounds:
`XEN-KITS-PUBLIC/VERDICTS.md`. The claim in `JUDGE-QUEUE/claimed/XKe2e2-xen-02-vcpu-time-remote-update` can stay;
no judge should process `items/XKe2e2-xen-02-vcpu-time-remote-update.json`.
