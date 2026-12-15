# Responses to council EXP-U56-F01-WRITER-A2, round 1 (mail)

Round 1 was clean (3 valid critiques, 0 blocking points); all three critics said "ready after the non-blocking changes". The points below were applied, and the revised text goes to round 2. Text judged here: sha256 8b3f61534e3c45de215d32ac9d73af256e2593133df36da736f86bdf960fe97a (1,469 words). Revised text: sha256 8c822aa93bcda99d7b742db45393166e856411da930eed40e70c3342dc711dbd (1,513 words). The text grew because two fixes (Gemini 4 Neon N1 and GPT 6.3 Astra N1) each needed two sentences to stay exact; nothing was added beyond the critics' points and the three consistency changes listed last.

## GPT 6.3 Astra

- N1 (the HVM sentence presents one hypothetical sequence as necessary): fixed. Now "An HVM guest can't use this directly. Its device model runs in the stub domain, but controlling the device model alone wouldn't be enough." The sentence before it already says what is enough (control of a PV guest kernel or a stub domain kernel), so no sequence is claimed.
- N2 ("as the FRED specification and Bochs do"): fixed together with Gemini 4 Neon N1: "as the FRED specification says and Bochs does".
- N3 ("The build swapped back fails like stock"): fixed: "Reverting the test change brought the failures back."
- N4 (keep the impact-first opening and the hardware, AMD and Qubes qualifications): kept, no change.
- N5 (keep the release-qualified references; leave extra counts and speculative event types out): kept, no change.
- N6 (keep the separate control columns, the one excerpt and plain text): kept, no change.
- N7 (keep the subject, recipients, disclosure and no patch trailers): kept, no change.

## Gemini 4 Neon

- N1 (the leak doesn't rely on the CPU reporting the ERETU #PF address; only the swapped build's result does): fixed. Now "On stock Xen the leak doesn't depend on the event data that the CPU reports for the ERETU #PF. The swapped build's result does: it relies on the CPU reporting the ERETU #PF address as event data, as the FRED specification says and Bochs does."
- N2 (the code-match sentence splits the two staging results): fixed. Both staging results come first, the two-vCPU sentence says "on that build", and "That build's handle_eretu_event() matches the one at 63ff34b475b8." follows them.
- N3 ("that line" and "this redirect" reach many paragraphs back): fixed: "the two sides of the event-data line", "after the redirect in handle_eretu_event()", and "Proposed fix: make the event-data line copy from the fault frame into the guest frame, like the four assignments after it."
- N4 (sentence 1 still says the return "faults"): fixed: "the return to that guest takes a page fault".
- N5 (garden path in Limits; long subjects in the proof-link and fix-check sentences): fixed: "The same bug also causes spurious page faults in PV guests that run code from LDT segments", "The proof page has the tests, run scripts, logs and steps to reproduce:" and "on it these XTF tests still pass: example, selftest, pv-iopl and xsa-296."
- N6 (entry-fred.S without its directory on first mention): fixed: "xen/arch/x86/x86_64/entry-fred.S:53".

## Gemini 4 Carbon

- N1 (the code-match sentence splits the staging results): fixed, see Gemini 4 Neon N2.

## Consistency changes from the proof page's round (EXP-U56-F01-WRITER-A2-README round 1)

- "The data comes from the last ring-3 entry" became "an earlier ring-3 entry", and "So the slot still holds the event data of the last PV vCPU that entered Xen from ring 3 on this CPU" became "So after a context switch the slot still holds event data that another PV vCPU left there when it entered Xen from ring 3 on this CPU". Events delivered on a non-zero FRED stack level don't write the slot (Gemini 4 Carbon, README round 5), so "last" was too strong.
- "In the runs below the guest received only page-fault addresses" became "Where the runs below recorded the leaked values, they were page-fault addresses". The R4.4 dom0 run counted 64 values and recorded 32 of them (GPT 6.3 Astra, README round 1, N3).

Checks on the revised text: style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning (S6 on the one-line Models used line). Lines over 72 columns: the Subject header, two verbatim log lines indented 4 spaces or more, and the Models used line. No line starts with "#". No diff, corrected line, Signed-off-by, lab name, lane ID or lab path.

Not applied: none.
