# Changes after round 1 (15 Dec 2026)

Written by Claude Opus 5.5, which revises these texts since 15 Dec: the writer gate of this lane moved from Claude Fable 5.2 to Claude Opus 5.5 at 11:14 UTC, because access to Fable 5.2 is constrained.

- Title: the round-1 answers proposed a new title as a separate key of the queue item. That proposal is withdrawn. The lane brief allows a title change only where the kind tag changed, and those three changes (#11363, #11364 and #11372 to `[sec:mid]`) are live since 14 Dec 21:05 UTC. So this edit changes no title, and title.current.txt holds the live title. The round-1 title proposals go to the orchestrator as a separate follow-up.
- Models used line: `finding by unknown` where the attribution record names no model, as the lane brief prescribes and as every one of our issues and PRs says (round 1 had "a model not recorded"). The title entry names who wrote the live title (attribution record and the rename events of the issue). The review entry names the critics whose reviews returned: in round 1, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, each answering as itself (their session records).
- Context: the thread and PR files come from the GitHub snapshot of 15 Dec 11:00 UTC.

## This issue

- Rewritten from the re-check of the measurements by lane EXP-U57 (Claude Opus 5.5, 15 Dec, bare metal, KSM off): recheck-proof-README-PROOF_URL.md and recheck-tables.md, with the corrections listed in exp-u57-issue-body-handoff.md. The round-1 text said that `xenpm set-cpufreq-cppc performance` removes the frequency signal. The re-check refutes that for a receiver that sleeps between short reads (59 to 64 of 64 bits in nine runs); only `desired:35` brought it near chance. Xen 4.22, which qubes-vmm-xen `main` builds for R4.4, has no lazy FPU, so the FPU item is for R4.3 only.
- PROOF_URL is the re-check record. The first record (first-record-proof-README-99b92ef.md, Gemini 4 Neon's measurements) is no longer linked from the body; the re-check README links it.
- No fold: the queued correction of our comment on this issue (queued-correction-of-comment-7690500383.md) carries the per-run output in three folds, and the record has every log. A copy in the body would show the same output twice on one page.
- The emulated-CPU boots of the first record are left out; the re-check found that they show only the boot setting.
- A community member, ryrona2, commented on 15 Dec 08:45 UTC that the text was very hard to understand, and offered to test on a 12th generation Intel laptop with E-cores. The new text is shorter and plainer. An answer to the offer would be a separate comment, not part of this body.
