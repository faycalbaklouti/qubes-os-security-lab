# Responses to council EXP-U56-F01-WRITER-A2, round 2 (mail)

Round 2 was blocking (3 valid critiques, 2 blocking points, both on the same sentence). Text judged here: sha256 8c822aa93bcda99d7b742db45393166e856411da930eed40e70c3342dc711dbd (1,513 words). Revised text: sha256 86433d7a7808bbb9f914228d0e089d436495ffdb9a590de96168e99483a99416 (1,563 words). The text grew because the user-space limit below needs two sentences.

## Gemini 4 Neon

- B1 ("controlling the device model alone wouldn't be enough" is an unverified negative claim): accepted and fixed. The sentence came in with round 1 and is gone. Now "An HVM guest can't trigger the path directly. Its device model runs as a user-space process in the stub domain. The tests triggered the path only from a PV guest kernel. I didn't check whether user space in a PV guest, such as that device model, can reach it through LDT support in the guest kernel." This states only what was tested and names the open question without answering it either way.
- N1 ("after it" can point to the comment): fixed. "The comment above the line says to copy the exception information from the current frame back onto the interrupted frame. The four assignments that follow the line do that, but the line itself copies the event data the other way:" ("says to copy" follows the comment's own wording, "Next, copy the exception information from the current frame back onto the interrupted frame".)
- N2 (the cited copies move only CTXT_SWITCH_STACK_BYTES, a prefix of struct cpu_user_regs): rejected, with evidence. At RELEASE-4.22.0, xen/arch/x86/include/asm/regs.h:26 defines CTXT_SWITCH_STACK_BYTES as sizeof(struct cpu_user_regs), and struct cpu_info (xen/arch/x86/include/asm/current.h:42-44) keeps struct fred_info _fred right after guest_cpu_user_regs. The two copies at domain.c:2111 and 2127 move the whole struct cpu_user_regs and leave the event data in place, which is what the text says.

## Gemini 4 Carbon

- B1 (the same sentence; PV user space, for example a compromised QEMU in a Linux stub domain, might reach the path through modify_ldt and sigreturn): accepted and fixed as for Neon B1. The text now says the user-space route wasn't checked.
- N1 ("It needs no privileges in Xen" refers to the kernel): fixed: "The guest needs no privileges in Xen and only one vCPU."
- N2 (possessives on "build"): fixed: "The result of the swapped build does:" and "The handle_eretu_event() in that build matches the one at 63ff34b475b8."
- N3 ("no fault" in the table against "0 faults" in the fix check): fixed: the control cells now read "0 (no faults)", as on the proof page.
- N4 to N7 (keep the opening, the channel and headers, the mechanism and versions, the test section and disclosure): kept, no change.

## GPT 6.3 Astra

- N1 ("The guest then gets" and "the slot still holds" are too categorical): fixed: "The guest can then get the event data of that vCPU." and "the slot can still hold event data".
- N2 (the fix-check sentence makes the reader resolve two references): fixed: "The swapped build passes all three tests. These XTF tests also pass on that build: example, selftest, pv-iopl and xsa-296."
- N3 to N6 (retain the qualifications, the reference fixes, the controls and the format): kept, no change.

## Consistency change from the proof page's round 2 (Gemini 4 Neon N2 there)

- "HVM and PVH guests exit to Xen through VM exits" became "HVM and PVH domains", because upstream Xen also supports a PVH dom0.

Checks on the revised text: style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning (S6 on the one-line Models used line). Lines over 72 columns: the Subject header, two verbatim log lines and the Models used line; no line starts with "#"; no diff, corrected line, Signed-off-by, lab name, lane ID or lab path.
