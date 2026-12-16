# Plan: body of QubesOS/qubes-issues#11403

Author: anthropic/claude-fable-5-2. Title, unchanged: "stubdom xen_pt: 4-byte config writes skip the save-back in Patch0005 (1 << 32) [bug:low]".
State: open; labels C: Xen, P: minor, needs diagnosis, affects-4.3. No comments and no PR (non-security PRs are on hold since 14 Dec). So this issue has to carry the explanation itself.

## Problem
The posted summary holds a code line, a C explanation and a second symptom. Additional information has a 25-line inline diff, and the body has two folds, 10.9 KB in all. The template wants what the user sees first; the cause and the fix belong under Additional information as pointers.

## Facts and where each goes (V visible, F fold, L link only, X dropped)
- V summary: an HVM qube can't move a BAR of its PCI device with one 4-byte write while memory decoding is on. The BAR reads back the new address, but the device keeps answering at the old one until the guest writes the command register again. Normal use wasn't affected in my test (the Linux driver binds and works).
- V steps (5): the steps of the posted body, tightened; the guest script is linked and runs steps 2 to 5.
- V expected: after the write the device answers at the new address and the old address reads `0xffffffff`.
- V actual: the two decisive lines of the run with the shipped stubdomain, and one sentence saying how to read them.
- V cause: the one line of the QEMU patch that Qubes adds (permalink to line 51 at the commit of v4.3.4): it shifts an `int` by 32 bits for a 4-byte register, which is undefined. What the trace shows: the shipped build skips the save-back for a BAR. That the mask comes out as 0 is my inference and is marked ("I think"). QubesOS/qubes-vmm-xen-stubdom-linux#65 fixed the same kind of shift a few lines below (for #9003). `main` has the same line (read at 33cfacfd, not run).
- V second effect of the same loop: it passes the value that goes to the real device instead of the emulated bytes, so the cache line size register read `0x00` after the guest had written `0x10`.
- V fix pointer: a change that fixes both is in the proof folder as a diff. With it the device moved right after the write, and the driver and `lsusb` worked as before. Fixing only the shift probably isn't enough (reasoned from the handlers, marked with "probably").
- V why I see no security impact: the qube only gets a wrong view of a device it already controls. When a guest hits it: probably only if it moves a BAR without turning decoding off first.
- V where it ran: bare metal, VT-d, onboard xHCI `8086:43ed`, HVM qube on `fedora-44-xfce`.
- F the guest trace of the run with the shipped stubdomain (one fold, 44 lines, no lab names in it).
- L the runs of the rebuilt and the fixed QEMU, the scripts and hashes: the proof folder (tracker 8c6daa1d).
- X the inline diff, the fold of the fixed build, the register table (one sentence instead), the `w1cmask` paragraph.

## Options
A. One issue, symptom first; cause, second effect and the fix pointer under Additional information; the tested diff as a link; one fold.
B. As A, but keep the 25-line diff inline.
C. Split the second effect into its own issue.

Trade-offs: B saves a click for whoever fixes it but triples Additional information. C follows "one problem per issue" by the letter, but both effects come from the same loop, and the shift can't be fixed without deciding what the loop writes.

## Which one the maintainers would prefer: A
- qubes-description-quality D3.7: Additional information points (cause pointer, fix link), it doesn't narrate.
- https://github.com/QubesOS/qubes-issues/issues/11107 (fixed in 4.7 days without a comment): the summary names the cause and Additional information carries the reporter's local change; a link to a tested diff serves the same purpose.
- HW42's "Please open separate issues for separate problems" on https://github.com/QubesOS/qubes-issues/issues/11331 was about two unrelated code paths; here it is one loop and one change.
No maintainer has commented on this issue, so the preference is my inference from these sources.

## Model line
Finding by unknown, verification by Claude Opus 5.5 (record), review by this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 5, Claude Opus 5.5 2). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-1/RESPONSES.md.
- A stays: one issue for the one hunk, the tested diff linked, not inlined. The evidence for linking is D3.7 and core-admin#905 (ben-grande on repetition), not #11107, which carried a short diff inline.
- The cause is marked as an inference with its reason; the trace only fits it. The second effect gives the two readings and links the fixed build's log.
- Step 1 is the recorded setup; the device limits of the guest script are stated; the link text carries no lane prefix.
- The scope sentence names every 4-byte register and what was tested, and the Linux inference is limited to the stale mapping.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: incomplete, one valid critique (GPT 6.3 Astra 4 blocking points; both Gemini critics timed out). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-2/RESPONSES.md.
- The shift is described as undefined, with the x86 result as one possible outcome; the trace is called consistent with it, not proof.
- The cache line size difference is marked as my inference, and the tested diff is described by what it changes.
- Step 1 names the device, its BAR and the reset option before the commands; `<dev>` is the address inside the qube.
- The Linux sentence is limited to 64-bit BARs and the usual setup of this controller; the BAR handler is linked at QEMU 9.0.2.
- Round 3 runs on this text.

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: blocking (2 valid critiques; GPT 6.3 Astra 1 blocking point; Gemini 4 Carbon timed out). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/RESPONSES.md.
- A stays. Step 1 names the device the reproduction needs (an unused xHCI controller with a 64 KiB memory BAR0 below 4 GiB) and the one tested; the qube gets its own step with the 1024 MB of the record, and the dom0 commands their own step.
- Additional information: the shift sentences are split and keep the observation apart from the code fact; the cache line size is tied to the dump the script takes after unbinding; the diff is described as a 64-bit mask plus saving the emulated bytes, with one sentence for its two other changes.
- Round 4 is the last regular round.

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: clean (3 valid critiques, 0 blocking points). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-4/RESPONSES.md.
- Gemini 4 Carbon gave its first valid critique of this text, so the model line names it now; that change needs a confirmation round, so the wording points the critics share are applied with it (the device ID the script requires, a 64-bit BAR in step 1, "app qube", "qube" instead of "guest" in the summary, conditional verbs in the shift chain, the shorter "trace fits" sentences, and the two sentences on what the diff changes).
- Round 5 is a confirmation round on these changes only.

