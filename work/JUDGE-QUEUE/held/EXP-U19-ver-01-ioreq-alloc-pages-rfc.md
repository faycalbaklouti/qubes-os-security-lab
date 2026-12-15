# held: EXP-U19-ver-01-ioreq-alloc-pages-rfc

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/EXP-U19-ver-01-ioreq-alloc-pages-rfc`.
Queue item: `JUDGE-QUEUE/items/EXP-U19-ver-01-ioreq-alloc-pages-rfc.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: not a security issue. Triggering it needs the device-model stub domain's privileges over its target (`XEN_DMOP_get_ioreq_server_info` and `XENMEM_acquire_resource` on the target's ioreq server; `EXP-U19-ver/SUMMARY.md`: "non-control PV64 XTF stubdom -> paused HVM target"). Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror) lists exactly that trigger as an ordinary bug: "the privileges of a device-model or stub domain over its target domain. A stub domain is considered secure until it has been compromised ... Fixing such a defect is defence in depth: worth doing, in public, as a bug". The effect (a freed page left mapped in the target) would otherwise count under step 3, so this is Xen's policy choice on the trigger, not a finding that the bug is harmless. Under the Qubes threat model, which treats the stub domain as reachable from the HVM guest through QEMU, EXP-U19-ver rated it `[sec:high]`; that is a Qubes-side question, not a reason to mail it as a Xen security fix.

Who wrote the patch: not Fable 5.2 (same records as EXP-U19-ver-02: patch by google/gemini-4-neon in EXP-U19; kit text by google/gemini-4-neon in EXP-U19-ver after a refusal fallback; Fable 5.2 verified and tested it).

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms. Different path from our 11 Dec "[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M" (Sent #58, Message-ID `<179702194587.2145632.16535361742872397876@proton.me>`), per `EXP-U19-ver/SUMMARY.md` and LESSONS.

Why held: not security under Xen's policy, so the stop on non-security submissions applies; it also needs a Fable patch pass and a non-Gemini text.

What would unblock it: Stays in the tracker under the user's stop on new non-security submissions (14 Dec ~10:15 UTC, "stop non security only"). It unblocks only if the user lifts that stop and Xen answers Jan's question (patches, bug reports without a patch, or neither); then a Fable 5.2 patch pass (or a plain report if Xen prefers that), the per-kit question from `XEN-VTD-REPLY-20261214/LESSONS-FOR-XEN-KITS.md`, Jan's new address, and a council round on the exact mail. If the orchestrator wants the Qubes-model rating acted on, that goes to the Qubes side (its security process), not to xen-devel.

## Superseded (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit. Xen can't take patches without a real person's Signed-off-by (Stefano Stabellini, xen-devel
15 Dec 01:30 +0100, archive msg01088), so nothing we send to a Xen list carries a patch. This kit is replaced by
the patchless security report in queue item `XEN-KITS-ioreq` (`XEN-KITS-PUBLIC/ioreq/mail.txt`, to
security@xenproject.org, saying the finding is public). Verdict and grounds: `XEN-KITS-PUBLIC/VERDICTS.md`.
The claim in `JUDGE-QUEUE/claimed/EXP-U19-ver-01-ioreq-alloc-pages-rfc` can stay; no judge should process `items/EXP-U19-ver-01-ioreq-alloc-pages-rfc.json`.
