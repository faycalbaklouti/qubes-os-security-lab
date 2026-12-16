# Round 1 responses (author Claude Opus 5.5)

Critic: GPT 6.3 Astra.

## Blocking
1. No fold. Accepted, kept short. The measurement comment on this issue already has four folds, so the body's fold holds only the decisive lines: FPU covert run 64/64 with eager FPU off, 0 of 7954615477 reads with it on, and the frequency decode lines for stock, `performance` and `desired:35`. The body links the comment and the re-check README at 16daf53b, and says the re-check replaced the first figures.
2. Kind. Kept `feat`, with the reason in the queue item's notes for the orchestrator. The demonstrated effects are an AVX-activity signal between qubes sharing a core and covert channels between cooperating qubes. The FPU signal was shown only with eager FPU forced off on Intel; AMD, where lazy FPU is the R4.3 default, was not tested. The clock channel is cooperative, which Qubes OS documents as not preventable. None of this is a demonstrated break of a non-cooperating qube under the default configuration. The request is to change defaults for extra isolation. The title stays.
3. Fixed-frequency claim. Accepted. "With a fixed `desired:35` neither receiver decoded the payload; `hdc=no` made no consistent difference." It is not offered as a general fix.
4. Disclosure and quotes. The live body (snapshot 16 Dec 03:03 UTC) has no edits after posting. The two comments are ours and ryrona2's; ryrona2 quotes nothing from the body. The checklist heading and line stay exactly, and the body ends with the one-sentence disclosure.

## Non-blocking
- Lead: accepted ("With `smt=off`, qubes still share some CPU resources ...").
- Parallel items: accepted. Each item says what is shared, under which conditions, and what was measured. No PKRU prerequisite. `eager-fpu=1` only for R4.3, and it is noted that Xen 4.22 rejects it.
- Lock hardening and the clock channel: accepted. Both stay as findings with no proposed default. Lock hardening: "the cost test was inconclusive". The clock channel: cooperative and documented as out of scope.
- Solution: accepted. Two requests: eager FPU by default in the R4.3 Xen build (no measurable cost on the tested Xeon), and keeping qubes off a shared E-core cluster on hybrid Intel CPUs (not measured, from the source). Optional documentation is kept separate.
- Examples: #9421 and #11335 are the two human feature requests the writer sees.
- The reply to ryrona2 is queued elsewhere and not duplicated.
