# EXP-U56-F01-WRITER-A2 lane notes

Continues EXP-U56-F01-WRITER (stranded on lanes4 since about 19:59Z). Its notes are copied here as NOTES-EXP-U56-F01-WRITER.md; its council records are in COUNCIL/EXP-U56-F01-WRITER (plan round 1, mail rounds 2-5) and COUNCIL/EXP-U56-F01-WRITER-README (rounds 1-5).

writer model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; family.note 2026-12-15T21:44:10Z: Fable 5.2 unavailable, writer gate picked Opus 5.5). council.py --author anthropic/claude-opus-5-5.
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality (+ qubes-code-quality references/repos/xen.md, qubes-description-quality references/security-writing.md) 2026-12-15T21:53:00Z
guide read: xen 2026-12-15T21:53:00Z
attempt-1 of this lane (21:26-21:36Z) ran no council and wrote nothing on aws (no A2 dir existed at 21:46Z).

## Starting state (21:47Z)

- Mail planned/xen-fred-eretu-mail.txt sha256 83a5b0625c73... equals COUNCIL/EXP-U56-F01-WRITER/round-5/inputs (arbiter round): RESULT clean, 3 valid critiques, 0 blocking, all three "ready after the non-blocking changes". No RESPONSES.md was written for round 5.
- Proof README sha256 63c41650378d... equals COUNCIL/EXP-U56-F01-WRITER-README/round-5/inputs (arbiter round): RESULT blocking, 4 blocking points (Gemini 4 Neon 3, Gemini 4 Carbon 1), GPT 6.3 Astra 0. No RESPONSES.md was written for round 5.

## Duplicate check again, 2026-12-15T21:58:58Z: none found

- xen-devel 2026-12 thread index up to msg01169 (old check went to msg01160): msg01161-01169 are riscv, tools, VT-d, XSA-552 (vCPU time area race), hw/xen, AMD IOMMU. FRED subjects this month: msg00554-00558 "x86/shutdown: Move out of FRED mode for triple-fault reboot" and msg00203 "[PATCH v8 50/65] x86/traps: refresh the BSP's rsp0 under FRED when its stack moves"; neither touches the ERETU event-data copy.
- XSA list (xenbits xsa.json): up to XSA-552 (15 Dec 19:21); no title with FRED, ERETU, event data, cr2 or page-fault address.
- xen.git (xenbits, ls-remote and a shallow fetch since 2026-11-20 in tmp/xen on aws2): staging 63ff34b475b8 (was 217b999d4264) line 2552 still copies the guest frame's event data onto the fault frame; stable-4.22 59e7e3917930 (was 0de4c39a865c) line 2578, same; stable-4.21 5304bfb1577b (was ae2d74419311) line 2576, same. New commits are XSA backports (x86/time, guest physical areas, gnttab, p2m bounds, IOMMU flush, xpti GDT/LDT, tools); since 217b999d4264 only two staging commits touch traps.c, entry-fred.S, x86/domain.c or current.h, and neither changes handle_eretu_event().
- JUDGE-QUEUE items, claimed, done, held, held-archive, held-released, prejudge, verdicts, verdicts-superseded: no U56, FRED or ERETU match. EXP-U56-F01-WRITER queued nothing.
- Tracker 3c948deb (21:47Z): docs/submissions.md has no FRED or ERETU entry. The tracker's work/ mirror (commit "work: mirror lab working data") already carries EXP-U56-F01-WRITER's notes and council records, so the research is public in our tracker.

## Model attribution checked (22:05Z), unique assistant messages from message_end events on aws2

- EXP-U56 (finder): Claude Opus 5.5 584 (562 with tool calls, 21 errors); Gemini 4 Neon 13 (12 with tool calls, the log recheck); ai-gateway Opus 5.5 10 and Fable 5.2 1, all 502 connection errors in attempt-1 with no content.
- EXP-U56-ver (verifier): Gemini 4 Neon 55 (46 with tool calls); Gemini 4 Carbon 31 (19 with tool calls); Opus 5.5 2, both declined by cyber safeguards, no content.
- EXP-U56-F01-WRITER-A2 attempt-1: Opus 5.5 8 (reads only: todo, eval, read), GPT 6.3 Astra 3, all errors with no tool calls: it wrote nothing.
- So the Models used line stands: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Finder and verifier are different families (Anthropic, Google).

## Facts rechecked for the revised texts (22:00-22:10Z)

- handle_eretu_event() sha256 prefix d2f2756579005f04 at 3ddf525d3708, 217b999d4264, staging 63ff34b475b8 and stable-4.22 59e7e3917930.
- RELEASE-4.22.0 (d45d5687f144): traps.c 1804 pv_inject_page_fault, 2358 handle_PF(regs, fi->edata), 2552 recover = entry_FRED_R3, 2578 the reversed copy, 2637 handle_eretu_event(regs); entry-fred.S 17 call entry_from_pv, 53 eretu, 69 call entry_from_xen; domain.c 2111 and 2127 the two CTXT_SWITCH_STACK_BYTES copies. On stable-4.22 the traps.c and entry-fred.S lines are the same, but the XSA backports moved the domain.c lines, so the mail names RELEASE-4.22.0 there.
- Boot lines in all 66 serial logs of the proof folder: the 50 fred1 runs print "Using FRED event delivery", the 16 fred0 runs "Using IDT event delivery".
- Proof folder scrub (298 files, 2.2 MB): no lab host name, IP, lane ID, lab path, boot ID value or instance ID (every meta.txt has "host emulation-host boot_id <removed> ksm_run 1"; scripts only contain the $(hostname) and boot_id commands); no .diff, .patch or corrected line; no binaries; the only prose file is README.md.

## Council in this lane

- Old items answered: COUNCIL/EXP-U56-F01-WRITER/round-5/RESPONSES.md (arbiter, clean, all non-blocking points applied) and COUNCIL/EXP-U56-F01-WRITER-README/round-5/RESPONSES.md (arbiter, 4 blocking points; the author followed the arbiter on each).
- EXP-U56-F01-WRITER-A2 round 1 (mail, sha256 8b3f61534e3c45de215d32ac9d73af256e2593133df36da736f86bdf960fe97a): clean, 3 valid, 0 blocking; answered in its RESPONSES.md; revised to 8c822aa93bcda99d7b742db45393166e856411da930eed40e70c3342dc711dbd.
- EXP-U56-F01-WRITER-A2-README round 1 (README, sha256 c7b370f77503af677f31805768af7bb36149078f2a5f5fb443dab31693f5cc33): clean, 3 valid, 0 blocking; answered; revised to 86b8afa114ad70760dd4df6f51ccacaa3c2832baa8d840049a295a5ced1ec7fc.
- Round 2 on both started 22:31Z.

## Style warnings on the final texts (one sentence each)

- Mail, S6 on the Models used line: it stays one physical line because the mail checker fails model names on any other line.
- README, S6 on the Models used line: same reason.
- Mail run without --title: the Xen subject follows Xen's component: summary form and carries no [kind:priority] tag by plan decision 2, so --title would fail on the missing tag.
- render_md: run without its browser table-width measurement (no playwright on aws2); all other checks 0 errors, 0 warnings.

## Rounds 2-4 and queue (22:31-23:04Z)

- EXP-U56-F01-WRITER-A2 round 2 (mail 8c822aa93bcda99d7b742db45393166e856411da930eed40e70c3342dc711dbd): blocking 2 (Gemini 4 Neon B1, Gemini 4 Carbon B1, same sentence: the round-1 claim that controlling the device model alone wouldn't be enough). Replaced with the tested scope (PV guest kernel only) and the untested user-space route. Neon N2 (CTXT_SWITCH_STACK_BYTES a prefix) rejected: regs.h:26 at RELEASE-4.22.0 defines it as sizeof(struct cpu_user_regs). Revised to 86433d7a7808bbb9f914228d0e089d436495ffdb9a590de96168e99483a99416.
- EXP-U56-F01-WRITER-A2-README round 2 (86b8afa114ad70760dd4df6f51ccacaa3c2832baa8d840049a295a5ced1ec7fc): blocking 1 (Neon B1, same sentence); fixed the same way. Revised to b587b52d78d2c27f838e84df5f9670544587f0c7c2e6a349c7a8ef247e40ab59.
- Round 3: both clean. Applied "when Xen uses FRED" (both), "each faulting return gave the guest one event-data value, usually its own" (mail) and "the only source change between the three Xen 4.22.0 builds" (README); answered the rest. Revised to mail de38f03e9e148e43890a1dc26ad0363b4b38cdf2dc3a1ab2b9d95857469ddc6d, README 9116687215bc4e6df319361d8e40453974c3c4e2c666e52ddf280eda96ceefd0.
- Round 4: both clean, no change (last round). Open follow-up: the static C library prerequisite on the proof page (README round 4, Neon N2).
- Queued 23:03Z: JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json (generated by mkqueue-a2.py from queue-base-a2.json; council_last_artifact_matches_text and readme_council_last_artifact_matches_readme both true). Pre-queue check 23:02Z: judge queue clean, xen-devel to msg01170 (unrelated gnttab reply), XSA list to 552.


## Hold answer, 2026-12-17T01:18:50Z (writer: anthropic/claude-opus-5-5)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (rules as in context; no text was rewritten, only the planned one-token link substitution) 2026-12-17T01:18:50Z

- Hold (JQ-MAIL-XEN-U56-R, 15 Dec 23:15Z): publish the proof page, then replace PROOF_URL. The page was already public: tracker 30df593d4b56 (16 Dec 00:48Z, after the hold) is in origin/main eb0c11343e85. Its README is byte-identical to the approved one (9116687215bc...), shared files are identical, and it has the full serial logs. public_scan 0 hits / 298 files. The raw README loads publicly (HTTP 200, same sha256). Not republished: the lane folder lacks the serial logs.
- PLAN.md: "Answer to the pre-judge hold" section. Council EXP-U56-F01-WRITER-A2-HOLD1 round 1 (plan): clean, GPT 6.3 Astra, 0 blocking. All 4 non-blocking points applied, answers in RESPONSES-EXP-U56-F01-WRITER-A2-HOLD1-round-1.md.
- Mail: PROOF_URL (line 57) -> https://github.com/faycalbaklouti/qubes-os-security-lab/blob/30df593d4b5621e0f37277967c9616f3d70324d6/proofs/xen__x86-fred-eretu-event-leak/README.md. Original kept as planned/xen-fred-eretu-mail.txt.with-placeholder-de38f03e. New sha256 db23e21121bfb19c31b4ef97969c757319f76864f4619b9994bb7750bcae70fc; diff shows one line. style-check --kind mail --repo xen-project/xen: 0 FAIL, 1 WARN (S6 on the Models used line, which must stay one physical line).
- Rechecked: xen-devel 2026-12 runs to msg01283, with no FRED/ERETU thread after msg01173. The newest XSA is 552. Jan Beulich's MAINTAINERS address is <email> (msg00667), as in Cc.
- Item JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json updated in place (text_sha256, text_sha256_with_placeholder, proof_url, proof_published_commit, council.hold1_plan, model_record, notes). It is now newer than its verdict. JUDGE-QUEUE/claimed/EXP-U56-F01-WRITER-A2/by-JQ-MAIL-XEN-U56-R was left for the pipeline.

## Route change to security@xenproject.org (attempt 3, 2026-12-17T02:04:04Z)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T02:04:04Z (writer: Claude Opus 5.5, anthropic/claude-opus-5-5, PI_MODEL on aws2)
- Read: ORCHESTRATOR-DECISIONS.md (01:45Z route decision; allowed after the last prose round: the To/Cc headers and one or two sentences), the 01:55Z verdict (hold: route only; wants the no-embargo statement and the link near the top and a decision, with reason, on the five individual Cc's), and the four XEN-KITS reports (To security@xenproject.org, no Cc, public note as the second paragraph).
- Cc decision: none. The decision says security@xenproject.org alone; rule 1 of Xen's AGENTS.md at staging (GitHub mirror, read 02:07Z; xenbits served a bot check) says "A possible security issue goes to security@xenproject.org first, and nowhere else."; the XEN-KITS reports went without Cc.
- Placement (b), the second paragraph, as in PLAN.md; the proof-page sentence and the link moved unchanged.
- Checks: the planned mail was db23e211 (kept as planned/xen-fred-eretu-mail.txt.before-route-db23e211) and is now 61b37e65. The diff against the round-4 input (route-change-vs-round4.txt) has only the header lines, the new paragraph with the link, and the removed old paragraph with its PROOF_URL line. "xen-devel", "lists.xenproject.org", "Cc:" and "the list" no longer occur, and the link occurs once. The raw README at 30df593 loads without login (HTTP 200, sha256 9116687215bc..., the council-approved README), and 30df593 is an ancestor of the tracker's origin/main.
- style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning (S6 on the one-line Models used line, kept on one line as in every round). The INFO [low] items are all in unchanged text; line 13 ("has the tests") is the moved proof-page sentence, where the page holds the tests.
- Models used line unchanged: this session runs on Claude Opus 5.5 (PI_MODEL), which the line already names for the text.
- No council round: the decision allows exactly this change after the last prose round, and the mail judge diffs it against that round's input.
- Queue item updated in place: target, headers (To security@xenproject.org, Cc empty), mail_sha256 and text_sha256 (61b37e65), council_last_artifact_matches_text false (it differs from round 4 by the PROOF_URL line and this change), route_change (what changed, the Cc reason, the diff path, the checks), the qubes-issues follow-up (now waits for the Xen security team's answer, since no xen-devel archive link will exist), model_record, and a new first notes entry. Backup: queue-item.prev-20261217T020908Z-before-route.json. JUDGE-QUEUE had nothing else for U56 in items, claimed, held or done.
- Nothing sent, posted or pushed.
