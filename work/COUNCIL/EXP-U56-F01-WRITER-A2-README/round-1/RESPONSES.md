# Responses to council EXP-U56-F01-WRITER-A2-README, round 1 (prose)

Round 1 was clean (3 valid critiques, 0 blocking points): Gemini 4 Neon and Gemini 4 Carbon said "ready", GPT 6.3 Astra "ready after the non-blocking changes". The points below were applied, and the revised page goes to round 2. Page judged here: sha256 c7b370f77503af677f31805768af7bb36149078f2a5f5fb443dab31693f5cc33 (4,004 words). Revised page: sha256 86b8afa114ad70760dd4df6f51ccacaa3c2832baa8d840049a295a5ced1ec7fc (4043 words).

## GPT 6.3 Astra

- N1 (the security-grounds sentence should say Xen reflects the fault): fixed: "When Xen reflects a page fault on the return to the guest, it gives the guest stale event data as the fault address."
- N2 ("After the reboot the command above prints ..." now points at the version check): fixed: "After rebooting, repeat the `xl dmesg` check. It should print `Using IDT event delivery`."
- N3 ("The tests saw only page-fault addresses" hides the unexplained R4.4 value): fixed: "The leaked values the tests identified were page-fault addresses. One value in an R4.4 run, 0x22f59000, stays unexplained, and the tests didn't check whether other kinds of event data can reach that slot."
- N4 ("arms" is experiment jargon): fixed: "run all the configurations" and "Build the candidate as another Xen image"; directory and file names are unchanged.
- N5, N6, N7 (keep the opening, the qualifications, the result order, the timing note, the exclusions and the folds): kept, no change.

## Gemini 4 Neon

- N1 (sentence 1 still says the return "faults"): fixed: "takes a page fault".
- N2 (a context switch both saves and restores only the register frame): fixed: "A context switch saves and restores only the register frame, not this slot. So after a context switch the slot still holds event data that another PV vCPU left there when it entered Xen from ring 3 on this CPU." For the same reason as Gemini 4 Carbon's round-5 point (events on a non-zero FRED stack level write elsewhere), "FRED writes it on every ring-3 entry of a PV vCPU into Xen" became "on ring-3 entries of PV vCPUs into Xen", and "the last ring-3 entry" in the security grounds became "an earlier ring-3 entry".
- N3 (long subject in the workaround): fixed: "With `fred=0`, stock Xen passed all four tests in the results table below on the emulated CPU."
- N4 (long subject and four identifiers in "Check a fix"): fixed: "The XTF `example` and `selftest` tests still pass. So do `pv-iopl` and `xsa-296`."
- N5 (dom0-victim is not an XTF test): fixed: "The tests are XTF tests, and the dom0 test adds a small Linux program for dom0 (sources in tests/):"

## Gemini 4 Carbon

- N1 (four identifiers and a long subject in "Check a fix"): fixed, see Gemini 4 Neon N4.
- N2 (tense and pronoun in the "usually 0" paragraph): fixed: "The fault address belongs to another domain when the returning vCPU is descheduled between that hypercall and the ERETU, and another PV vCPU takes a page fault from ring 3 meanwhile."

## Consistency change from the mail's round (EXP-U56-F01-WRITER-A2 round 1, GPT 6.3 Astra N1)

- "From an HVM qube, an attacker would first have to compromise its device model, which runs in the stub domain, and then take control of the stub domain kernel." became "An HVM qube can't use this directly. Its device model runs in the stub domain, but controlling the device model alone wouldn't be enough." The sentence before it says what is enough.

Checks on the revised page: style-check --kind issue --sec: 0 failures, 1 warning (S6 on the one-line Models used line). render_md checks: 0 errors, 0 warnings (the browser table-width measurement is skipped on aws2, which has no playwright). No lab name, lane ID or lab path.

Not applied: none.
