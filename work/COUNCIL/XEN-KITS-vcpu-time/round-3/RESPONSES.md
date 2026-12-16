# XEN-KITS-vcpu-time, answers to round 3

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra and
Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done.

New evidence for round 4 is in `evidence-vcpu-time.md`, sections "Added for round 4" and the run list after it. It
has the hypercall tables, the order of the unmap and the reference drop in map_guest_area(), every run on
e1b61f9f54f7 including the unpinned debug run, and the lock scope of the modified debug build.

## GPT 6.3 Astra

Blocking:
1. "I checked the PV and PVH paths": accepted, with evidence instead of removal. The evidence file now records the
   hypercall tables at 217b999d4264 (xen/include/hypercall-defs.c:234 and 264): vcpu_op is in the tables of pv32,
   pv64, hvm32 and hvm64 guests. The mail says "From the code, PV and PVH guests reach the same calls: vcpu_op is in
   the hypercall tables of 32- and 64-bit PV and HVM guests, and PVH guests use the HVM tables. I tested only HVM
   guests."
2. Late-write wording and the byte count: accepted ("A late write could then reach the page after Xen has dropped
   its reference to it. If the guest frees that page inside the window, the write could go to memory that by then
   belongs to Xen or another domain. I haven't shown that."). The byte count is gone.

Non-blocking:
- Recipient and subject: kept.
- Opening subject: accepted ("An x86 HVM guest kernel crashed ... The guest had two vCPUs.").
- Pinned and unpinned counts: accepted ("one of two runs with the outer QEMU threads pinned to two host CPUs crashed.
  The other pinned run and an unpinned run finished without a fault. On fd1959f8f6f5, both pinned runs crashed.").
- 2 December mail: done differently, as Neon 2 below.
- Classification question: kept.
- vcpu_info path: accepted in substance. It is in the source paragraph, split into its own sentences, and the scope
  paragraph says it was checked in the source only.
- Commit titles: kept unchanged, as exact commit subjects.
- Console lines: kept.
- Prototype result and its warning: kept, now with the run conditions (see Neon).
- D6 warnings: kept (verbatim "(XEN)" prefixes; Models used on one line).

## Gemini 4 Neon

Blocking:
1. PV and PVH paths: accepted, as Astra 1.
2. The conditional 2 December sentence: accepted, by removing it. This lane can't read the Sent folder, and a
   conditional is wrong under both outcomes. Both sentences are gone. The paragraph now says only what the public
   record shows: "The race has been public in my GitHub repository since 2 December. That first write-up claimed a
   host compromise, which I withdrew on 12 December, when I published the debug-build logs on fd1959f8f6f5." The
   queue item keeps a gate: the judge reads the Sent copy and notes in the done record whether the 2 December mail
   named this race. That changes no text.

Non-blocking:
- Run breakdown: accepted (see Astra).
- Singular release build: accepted ("The release build of e1b61f9f54f7 didn't fault in a pinned and an unpinned
  run").
- Five identifiers in one sentence: accepted ("I compared the source on 15 December. Both functions are the same on
  stable-4.18 to stable-4.22, and stable-4.17 has no mapped time area.").
- Heavy opening subject: accepted.
- Light verb and trailing adverb: accepted ("Xen also updates the time area of another vCPU in map_guest_area(), when
  one vCPU registers the vcpu_info area of another. A third vCPU can unregister the time area of that vCPU at the
  same time.").
- Dense disclosure sentence: accepted (split).
- "unmap after it": accepted ("unmap, unlocked").
- Prototype note: accepted with the conditions ("I also ran a debug build that takes the domain lock in
  update_secondary_system_time() around reading and writing the mapped area of a vCPU other than the current one.
  In a pinned run, both guests finished without a fault."). The warning that one clean run proves little stays.
