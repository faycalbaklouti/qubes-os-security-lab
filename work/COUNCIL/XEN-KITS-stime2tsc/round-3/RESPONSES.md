# XEN-KITS-stime2tsc, answers to round 3

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra and
Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done.

New evidence for round 4 is in `evidence-stime2tsc.md`, section "Added for round 4". It has the commit ids checked
with git, the live host TSC rate (2700.056 MHz, tsc_shift -1), the XTF skip rule, the unit-test shifts per frequency,
the hypercall tables, and what the 'd' dump and xl list showed.

## Gemini 4 Neon

Blocking:
1. The wrap doesn't put the first deadline in the past: accepted. The mechanism now says the wrap loses 2^62 ns,
   so the first TSC deadline for a timeout 2^62 ns + 1.5 s ahead lands about 1.5 s ahead. When it fires, the timer
   is still about 2^62 ns from expiring. timer_softirq_action() keeps it and programs a deadline for the same moment
   again, now in the past. The loop follows from there and is marked as inference ("I think this starts the
   stall.").

Non-blocking:
- 2 GHz precondition and the final addition: accepted. The precondition now says the TSC conversion has to
  overflow, which the unit test shows at 2.1 to 6.0 GHz. The fix sentence keeps "the shift or the final addition".
- Frequency endpoint: accepted. The two-bit shift is stated only for 2.1 to 3.5 GHz, the tested range.
- Heavy subjects in paragraph 1: accepted ("I pinned two guests to host CPU 1. The first, a 64-bit PV guest, ...").
- "tracker": accepted ("my GitHub repository").
- Repeated failure clause: accepted. Paragraph 1 has the observation, and the reproducer introduces only the dump.
- Build of the saturating run: accepted ("On a release build of e1b61f9f54f7 with stime2tsc() saturating, ...").

## GPT 6.3 Astra

Blocking:
1. Frequency bounds: accepted. Paragraph 2 states the tested range (2.1 to 6.0 GHz), the mechanism states the two-bit
   shift only for 2.1 to 3.5 GHz, and the reproducer asks for a TSC in that range. All three come from the unit-test
   log in the evidence file. The live host rate is given (2.7 GHz). No lower bound beyond the tested range is
   claimed.
2. Observation precision: accepted ("The second, an XTF selftest, then timed out after 40 seconds. xl list showed 0.0
   seconds of CPU time for it, and a dump with the Xen debug key 'd' showed __do_softirq() on the stack of CPU 1.").
3. fd1291a826e1: kept. The full id fd1291a826e17108d7c7f20c887847daba451ef4 and its subject were checked with git
   and are now in the evidence file.

Non-blocking:
- Recipient, subject, opening: kept.
- Repeated subjects: accepted.
- Preconditions before the SSH result: accepted (the SSH result closes paragraph 2).
- RFC sentence: accepted ("My 12 December RFC on xen-devel covered only the Viridian timer path.").
- One inference marker: accepted. The code facts are marked "From the code:", and the stall is marked "I think this
  starts the stall."
- Existing behaviour, sources, stable branches: kept.
- Reproducer and excerpt: kept. The exit status and the CPU time are in paragraph 1.
- "finished in 2 seconds after the timer was set": accepted ("the selftest after the timer took 2 seconds").
- Bare-metal sentence: accepted ("I ran Xen under KVM, which emulates the TSC-deadline timer, and didn't test bare
  metal.").
- Models used: kept on one line. It names every critic with a valid critique in any round.
