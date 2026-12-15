# held: EXP-U19-ver-02-stime2tsc-saturate-rfc

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/EXP-U19-ver-02-stime2tsc-saturate-rfc`.
Queue item: `JUDGE-QUEUE/items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: security, as far as shown. An HVM guest with the Viridian STIMER enlightenment (`HVMPV_stimer`, not enabled by default in Qubes OS) made `stime2tsc()` overflow and caused a host pCPU soft lockup on a release build (`CONFIG_DEBUG=n`): "watchdog: BUG: soft lockup - CPU#1 stuck for 26s!" (tracker `proofs/xenproject__xen__viridian-stimer-overflow/README.md`). That is AGENTS.md 5.1 step 1 (guest) and step 3 (livelock of the host). The default-guest entries (`VCPUOP_set_singleshot_timer`, `MSR_IA32_TSC_DEADLINE`) were shown reachable on stock staging with the overflow reproduced in an ASan/UBSan harness; the lockup was not re-run through them (`EXP-U19-ver/SUMMARY.md`, queue note). The Viridian entry already has its own fix on the list (our RFC of 12 Dec, Message-ID `<179710976338.3732406.5946460840315570186@proton.me>`).

Who wrote the patch: not Fable 5.2. `EXP-U19/SUMMARY.md`: "authoring of all five xen-staging patches ... ran on google/gemini-4-neon". `EXP-U19-ver/SUMMARY.md`: Fable 5.2 ran the code verification, maintainer-view review, builds and live tests, while "RFC mail kits, judge-queue manifests, SUMMARY.md, STATUS ... ran on google/gemini-4-neon after a refusal fallback". So both the code and the mailed text are Gemini's.

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms. Related but not a duplicate: the viridian RFC above (Sent #121) fixes only the Viridian entry.

Why held: needs a Fable patch pass, and its text needs a non-Gemini rewrite (user rule: Gemini never writes what we submit). LESSONS item 7 also found that its first paragraph claims more than was shown.

What would unblock it: a Fable 5.2 patch pass; a first paragraph scoped to what was shown (release-build lockup only through the Viridian entry; default-guest entries reachable, lockup not re-run); its two LESSONS questions first; sent as a reply in the viridian thread; Jan's new address; a council round; and the channel decision below.

Channel, if it goes out after the Fable pass: BRIEF.md's disclosure route (user standing rule, reconfirmed 12 Dec; "ignore xen embargo", 14 Dec ~10:4x UTC) sends it in public to xen-devel with security@xenproject.org in Cc. Xen's `AGENTS.md` rule 1 (lines 26-29) asks that a possible security issue prepared with an AI assistant go to security@xenproject.org first and nowhere else; LESSONS item 8 left the conflict to the orchestrator. Whatever the reply to Jan says about security fixes binds this kit: read `done/XEN-VTD-REPLY-20261214.md` (or its held record) first.

## Superseded (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit. Xen can't take patches without a real person's Signed-off-by (Stefano Stabellini, xen-devel
15 Dec 01:30 +0100, archive msg01088), so nothing we send to a Xen list carries a patch. This kit is replaced by
the patchless security report in queue item `XEN-KITS-stime2tsc` (`XEN-KITS-PUBLIC/stime2tsc/mail.txt`, to
security@xenproject.org, saying the finding is public). Verdict and grounds: `XEN-KITS-PUBLIC/VERDICTS.md`.
The claim in `JUDGE-QUEUE/claimed/EXP-U19-ver-02-stime2tsc-saturate-rfc` can stay; no judge should process `items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json`.
