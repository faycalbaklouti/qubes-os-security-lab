# XEN-KITS-stime2tsc, answers to round 4

Author of the answers: Claude Opus 5.5, 2026-12-15. RESULT: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4
Carbon, 0 blocking points). The mail stays exactly as judged in this round: the council skill stops at a clean
result and allows four rounds in all, and none of the points below finds a claim that is false or goes beyond the
evidence. Points about the linked proof page were applied there; the proof README is context, not a round artifact.

## GPT 6.3 Astra (no blocking points)

- "shows for TSCs of 2.1 to 6.0 GHz" suggests continuous coverage: kept. The sentence reports the range the unit test
  covered, and evidence-stime2tsc.md lists the frequencies tested and the shift at each.
- "Clamping only the single-shot timer hypercall would leave the other paths open": kept. SCHEDOP_poll, the Viridian
  timers and the vLAPIC TSC-deadline MSR reach the same stime2tsc() through reprogram_timer() (evidence, "Other guest
  paths"). The sentence argues for fixing the shared conversion; it doesn't claim each path stalls the same way.
- Split the softirq sentence after "that CPU": kept. It is three short clauses under one "would", inside the part
  marked as inference.
- Combine "I tested CPU 1 only." with "I tested only a PV guest": kept. They are two separate limits.
- "I checked the other guest paths ... in the source only": kept. The sentence closes the list of limits of this
  report; the earlier live Viridian result is a separate proof.
- Proof README, "never scheduled again": applied in the README (summary table and opening now give the 40-second
  observation).
- Retained items (recipient, publication history, format, subject, scope, sources, disclosure): kept.
- CHOICE, fixing the shared conversion: agreed; the mail describes saturation as the tested example only.

## Gemini 4 Neon (no blocking points)

- "the selftest after the timer took 2 seconds" without the pass result: kept. The times are what the comparison
  needs; the logs show the result ("Test result: SUCCESS" in logs/w2/far_fixn-dom0.log).
- Eight-word subject "a dump with the Xen debug key 'd'": kept. It names the observation exactly.
- "conversion" twice in one sentence: kept.
- Paragraph 4 length and the adverb "again": kept. The paragraph is one argument, from the overflow to the
  comparison with do_set_timer_op().
- No role label after time.c:1179 stime2tsc(): kept. The function name is its role in this list.

## Gemini 4 Carbon (no blocking points)

- Route, format, subject, grounds, call chain, limits: kept, as the critic advises.
- The 12 December RFC has no link or subject: applied on the linked page. The proof README now names it, "x86/viridian:
  prevent overflow and zero interval in start_stimer()", with its archive link (msg00923). The mail keeps the date.
- fd1291a826e1 also added stime2tsc(): kept. The sentence dates Xen's preference for the TSC-deadline timer, which is
  the precondition; the report asks for no Fixes tag.
- D0 audit and the Models used line: agreed; the line stays one physical line.
