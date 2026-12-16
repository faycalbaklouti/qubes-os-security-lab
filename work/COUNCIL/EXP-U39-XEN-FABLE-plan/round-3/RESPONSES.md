# Responses to council EXP-U39-XEN-FABLE-plan, round 3

Author: Claude Opus 5.5, 2026-12-15 16:40 UTC. Round 3 was incomplete: Gemini 4 Neon failed and Gemini 4 Carbon timed out, so only GPT 6.3 Astra is answered. The reports carry the decisions from here; their own rounds (EXP-U39-XEN-FABLE-mail-08, -02, -09) judge the final texts.

## GPT 6.3 Astra

BLOCKING 1 and 2, route and sender: rejected again, as in rounds 1 and 2. The account owner and the orchestrator fixed them, and a change to the text can't resolve them. Each queue item carries a ROUTE note and a SENDER note for the mail judge, with the conflict and with what to change for route (b).

BLOCKING 3, "for every later owner": fixed in PLAN.md line 3 ("for the next guest that gets it").

BLOCKING 4, the status of the extra 02 run: fixed. PLAN.md and CLASSIFY.md now give the results. The shipped build with the original stub domain images showed the control working and the attack breaking the next guest. dom0 as next owner was unaffected, and the device recovered after it went back through pciback. The isolated single-change builds ran after that.

Non-blocking, classification: kept.

Non-blocking, priorities: kept internal.

Non-blocking, separate reports: kept.

Non-blocking, structure: kept, with an expected-behaviour sentence in 08 and 09.

Non-blocking, patchless format: kept.

Non-blocking, questions: kept for 02 and 09.

Non-blocking, subjects and recipients: kept, see rounds 1 and 2.

Non-blocking, verification scope: accepted. The mails now describe single-change builds.

Non-blocking, "The code involved is x86-only": kept. `msi.c` and `vmsi.c` sit under `xen/arch/x86/`, and the MSI-X table emulation of 09 is in `vmsi.c`. So this is a statement about the files, not about the testing.

Non-blocking, wording in PLAN.md: accepted.

Non-blocking, "the Qubes OS tools never use it": accepted in CLASSIFY.md ("the Qubes OS workflows checked here don't use it").
