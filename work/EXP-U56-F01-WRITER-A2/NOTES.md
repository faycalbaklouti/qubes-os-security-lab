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
