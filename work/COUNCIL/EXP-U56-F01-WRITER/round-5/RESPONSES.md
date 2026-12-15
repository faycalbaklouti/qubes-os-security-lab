# Responses to council EXP-U56-F01-WRITER, round 5 (mail, arbiter round)

Written by lane EXP-U56-F01-WRITER-A2 (Claude Opus 5.5), which continues EXP-U56-F01-WRITER after its host became unreachable at about 19:59Z. Round 5 was clean (3 valid critiques, 0 blocking points); all three critics said "ready after the non-blocking changes". Every point below was applied to the text that goes to the confirmation round COUNCIL/EXP-U56-F01-WRITER-A2/round-1.

Text judged here: sha256 83a5b0625c738180816229fd9b8df6cfd3851ec2762f4d0c05f3a5d42ca3c5f5 (1,492 words). Revised text: sha256 8b3f61534e3c45de215d32ac9d73af256e2593133df36da736f86bdf960fe97a (1,469 words).

Also changed without a critic asking:
- Branch heads refreshed (21:50Z): staging 63ff34b475b8, stable-4.22 59e7e3917930, stable-4.21 5304bfb1577b. handle_eretu_event() is byte-identical at 3ddf525d3708, 63ff34b475b8 and 59e7e3917930, and the faulty line is still at 2552, 2578 and 2576.
- The domain.c reference now names RELEASE-4.22.0 (d45d5687f144): the XSA backports on stable-4.22 moved those lines, and at the tag lines 2111 and 2127 are the two context-switch copies.
- The list of untested event-data kinds (#DB bits, NMI source bitmap, XFD_ERR) was replaced by "I didn't check whether other kinds of event data can leak this way", for the reason Gemini 4 Carbon gave on the proof page (README round 5, B1).

## GPT 6.3 Astra

- N1 (the HVM sentence names a particular compromise sequence): fixed. Now "From an HVM guest, an attacker would first have to compromise its device model, which runs in the stub domain, and then take control of the stub domain kernel." Both steps stay, because Gemini 4 Neon (N2) asked for the chain and a Qubes reader needs to see that a device-model compromise alone is not enough.
- N2 ("Each faulting return that Xen reflects to the guest hands it stale event data" generalizes): fixed. Now "If the return to the guest takes a #PF that Xen reflects, the guest gets stale event data as %cr2."
- N3 ("It passed them with the swapped build and fred=0" reads as one configuration): fixed by removing that sentence with the first-set narration (N5). The table shows the two controls in separate columns.
- N4 (delete the second "I expect" sentence): fixed, deleted.
- N5 (leave the first set's extra count in the linked evidence): fixed. The mail no longer names the two run sets; the proof page keeps both.

## Gemini 4 Neon

- N1 (narrow the sentence to #PF, shorter subject): fixed, see Astra N2.
- N2 (the device model runs inside the stub domain, so the chain read backwards): fixed, see Astra N1.
- N3 ("after a hardware event from ring 3" leaves out SYSCALL, SYSENTER and INT n): fixed. Now "after an event from ring 3, for which the CPU writes the event data itself, or after this redirect."
- N4 (domain.c without its directory): fixed: "xen/arch/x86/domain.c:2111 and 2127 at RELEASE-4.22.0".
- N5 (two pronouns in the workaround sentence): fixed: "Until this is fixed, booting Xen with fred=0 avoids the leak."
- N6 (staging sentence: long subject, two-vCPU test not introduced, controls ambiguous): fixed. Now "On staging, a build of 3ddf525d3708 failed the one-vCPU test. Its handle_eretu_event() matches the one at 63ff34b475b8. In a two-vCPU variant, where a second vCPU of the same guest spins on a #PF, 3 of 20,000 returns carried that vCPU's address." The controls sentence is gone (Astra N3), and "didn't run" became "have no result", since those runs started and failed in the toolstack.
- N7 ("such returns" unspecified; "The tests are XTF tests" also covers the dom0 test): fixed. Both test lines now say "the read-only LDT return", and the lead says "The guest tests are XTF tests, and the dom0 test adds a small dom0 program."
- N8 (drop the final "I expect" sentence): fixed, see Astra N4.

## Gemini 4 Carbon

- N1 (delete or narrow the "I expect" sentence): fixed, deleted.
- N2 ("dom0 there on a FRED machine" stacks two locatives): fixed, "there" removed.
- N3 (first and second run sets narrated across four paragraphs): fixed. The mail gives one matrix, the R4.4 and staging results and the trace without naming the sets; the trace lead is now "The stock dom0 run printed".
- N4 ("such returns" ambiguous): fixed, see Neon N7.
- N5 (citation style in the five steps; sentences starting with a bare version number): fixed. Each step cites its location in parentheses right after the thing cited; the affected-versions paragraph starts its sentences with "Xen 4.21.1" and "Xen 4.21.0", and "It is x86-64 only" became "The bug is x86-64 only".

Not applied: none.
