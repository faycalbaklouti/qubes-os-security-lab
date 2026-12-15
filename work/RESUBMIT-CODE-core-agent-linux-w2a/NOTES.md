# Lane notes: RESUBMIT-CODE-core-agent-linux-w2a

- lane host: <lab-host> (boot_id f5499e3c-8777-430a-b19c-e05bdad32330), lab host aws: <lab-host> (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725)
- session model: anthropic/claude-fable-5-2 (PI_MODEL=claude-fable-5-2), started 2026-12-14T21:39:10Z
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-14T21:41:50Z
  sha256 (first 8) of each SKILL.md:
  - qubes-code-quality 89ff5616
  - qubes-description-quality f4e23140
  - clear-human-communication ce0062ea
  - qubes-submission-council c4bf7894
  - qubes-maintainer-review cac13d2e
  - guide 7faf2c3f
- guide read: qubes-core-agent-linux 2026-12-14T21:41:50Z (references/repos/qubes-core-agent-linux.md and families/agent-dom0.md)
- rules read: /srv/lanes/rules/BRIEF.md, PROOF-RULES.md, REVIEW-RULES.md; DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6); JUDGE-QUEUE/README.md; council.py
- 2026-12-15T11:09:48Z resume (session model anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5; writer gate moved the lane from Fable 5.2 to Opus 5.5 at 2026-12-15T11:04:12Z)
- skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T11:09:48Z
- guide read: qubes-core-agent-linux 7faf2c3f (references/repos/qubes-core-agent-linux.md, families/agent-dom0.md) 2026-12-15T11:09:48Z
- rules re-read 2026-12-15T11:09:48Z: council.py (changed 2026-12-14T22:22Z), live JUDGE-QUEUE/README.md, OPS-RESUBMIT-APPLY README + TEMPLATE-NOTES, DUP-999-ROOTCAUSE/INSTRUCTIONS.md (md5 0956be2f, unchanged)
- resume state check 2026-12-15T11:09:48Z: attempt 1 (21:39-01:11) stalled at 22:14 on harness errors after the disk filled; attempts 2-3 hit only provider errors. No DECISION, code, council round or queue item existed. Only qube ever created by this lane: e2e-calw2a-m on perf2bm, gone (qvm-ls checked 2026-12-15T11:09:48Z). No lock held by this lane on any lab. Halted qubes e2e-w2a-* on perf3bm belong to lane RESUBMIT-CODE-core-admin-w2a (SWAP.log lines 176-218), not this lane.
- 2026-12-15T11:47:58Z resume in a long-lived session (session model anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5, writer gate)
- skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T11:47:58Z
- guide read: qubes-core-agent-linux 7faf2c3f (references/repos/qubes-core-agent-linux.md, families/agent-dom0.md 3549dd25) 2026-12-15T11:47:58Z
- rules re-read 2026-12-15T11:47:58Z: live JUDGE-QUEUE/README.md (md5 7addfe22, changed: held/done markers decide), OPS-RESUBMIT-APPLY/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md (md5 0956be2f, unchanged)
- state check 2026-12-15T11:47:58Z: no VM, qube or lock of this lane on perf2bm, perf3bm, aws3, aws4; no queue item of this lane in items/claimed/done/held
- 2026-12-15T13:50:02Z resume in a long-lived session (session model anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5; the writer gate keeps the lane on Opus 5.5 while Fable 5.2 is constrained). Attempt 5 (11:44-13:08Z) only read; it ended on provider 400 errors ("claude-opus-5-5 is suspended"), started no VM, wrote no code.
- skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T13:50:02Z
- guide read: qubes-core-agent-linux 7faf2c3f (references/repos/qubes-core-agent-linux.md, families/agent-dom0.md 3549dd25) 2026-12-15T13:50:02Z
- rules re-read 2026-12-15T13:50:02Z: JUDGE-QUEUE/README.md md5 7addfe22, OPS-RESUBMIT-APPLY/README.md md5 82b3ee9a, DUP-999-ROOTCAUSE/INSTRUCTIONS.md md5 0956be2f (all unchanged), council.py (critics for author Opus 5.5: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon)
- state check 2026-12-15T13:50:02Z: no VM, qube or lock of this lane on perf2bm, perf3bm, aws3, aws4 (the halted e2e-w2a-* qubes on perf3bm belong to RESUBMIT-CODE-core-admin-w2a); no queue item for #703/#705/#707/#709/#710 in items, claimed, done, held or verdicts; upstream main still 573c5c057134b6966c2d507e671d7f55dfbd5e1b; PR heads unchanged (703 47c7d183, 705 64d6fd7d, 707 584cd300, 709 594b7e6f, 710 a70960a7); GitHub snapshot taken 2026-12-15T13:08:50Z, only #705 updated since 12 Dec (openQA bot, 14 Dec 23:27)
