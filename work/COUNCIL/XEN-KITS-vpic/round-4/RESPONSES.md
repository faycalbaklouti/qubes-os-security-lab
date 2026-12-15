# XEN-KITS-vpic, answers to round 4

Author of the answers: Claude Opus 5.5, 2026-12-15. RESULT: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4
Carbon, 0 blocking points). The mail stays exactly as judged in this round: the council skill stops at a clean
result and allows four rounds in all, and none of the points below finds a claim that is false or goes beyond the
evidence. Points about the linked proof page were applied there; the proof README is context, not a round artifact.

## GPT 6.3 Astra (no blocking points)

- "Xen loads and stores that whole mode byte" reads as an observation: kept. The paragraph opens "From the code, I
  think this is the race.", and the sentence says what a store to a 1-bit field of that byte does (save.h:309-333 in
  evidence-vpic.md).
- "In the build I ran on e1b61f9f54f7" is ambiguous: kept. The same sentence says this build holds the vPIC lock,
  which the unmodified build doesn't, so the two builds can't be confused.
- Split the publication sentence: kept. It is one sentence with two dates and one "too".
- Proof README, "so their runs hold for it too": applied in the README ("I compared those functions in the source
  but didn't boot that revision.").
- Retained items (subject, grounds first, scope, plain text, one link, the fix in words, disclosure): kept.
- CHOICE, option B: agreed; it is the route in PLAN.md.

## Gemini 4 Neon (no blocking points)

- "The test harness saw the panic about 20 seconds after ..." (T2, W9): kept. The harness is the run script the link
  line names, and the timing tells the reader how quickly the race fires.
- "the logs of the runs quoted here": kept. Every run the mail cites, quoted or described, has its log in the linked
  folder.
- "That build also held the lock for the other register reads" is not on the linked page: applied in the proof
  README ("Earlier runs" row for logs/2026-12-12/vpic/fixed-*, from evidence-vpic.md line 64-65).
- "with the tested tree" in the singular: kept. The source comparison was made against e1b61f9f54f7, the tree of
  the quoted run.

## Gemini 4 Carbon (no blocking points)

- The EOI sentence in step 3: kept. vCPU 0 is the subject of the step, and "raises IRQ4 again" continues its list of
  actions.
- Locking trade-off (holding the lock across the whole read): kept. The fix paragraph says what a fix has to do and
  reports the tested builds without proposing either as the design; Xen chooses the implementation.
- Move the 20-second observation to the console paragraph: kept in paragraph 1, where it says how reliably the guest
  crashes the host.
- The S6 warning on the Models used line: agreed, it stays one physical line.
