# XEN-KITS-vcpu-time, answers to round 2

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra (blocks)
and Gemini 4 Neon (ready after the non-blocking changes). Gemini 4 Carbon timed out (900 s) and counts as not done.

New evidence for round 3 is in `evidence-vcpu-time.md`, section "Added for round 3": the stable comparison
(stable-4.18 to stable-4.22 the same; stable-4.17 has no mapped time area), the map_guest_area() lines, the console
lines with the error code and the faulting address, and the note on the 2 December mail.

## GPT 6.3 Astra

Blocking:
1. "can make Xen write the time data": accepted. The opening now states only the observation: the guest kernel
   crashed a debug build during a secondary time-area update. The write is described as the code path.
2. "which widens the window": accepted (deleted from the mail and from the proof README).
3. The 2 December mail: accepted. The sentence is now true either way: "I also sent this address a list of Xen
   findings on 2 December. If it named a vcpu_time race, this report replaces that item." The queue item also makes
   the judge check the Sent copy before sending.

Non-blocking:
- Subject: accepted ("x86/time: remote update races with time-area unregistration").
- "It happened": accepted ("Xen crashed in 1 of 3 runs ...").
- Public status earlier: accepted (it follows the observed results).
- "From the code, this is the race.": accepted (deleted).
- Modified debug build: accepted ("On a debug build that holds the domain lock around the remote update, both guests
  finished without a fault. One clean run doesn't show that this change fixes the race, ...").
- Scope sentence: accepted ("I tested only HVM guests, nested under KVM. I checked ... in the source.").
- D6 warnings: kept (the "(XEN)" prefixes are verbatim console output; Models used is one line).

## Gemini 4 Neon

Non-blocking:
- vcpu_info case: accepted ("Xen makes the same kind of remote update in map_guest_area() when one vCPU registers the
  vcpu_info area of another, and there a third vCPU can unregister the time area meanwhile."). map_guest_area()
  pauses the target vCPU, but VCPUOP_register_vcpu_time_phys_area can name another vCPU too.
- Directmap boundary details: kept at "below the directmap limit". The exact limit is in the evidence file and is
  one source line away for a reader.
- Opening modality and run precision: done in this revision.
- Fault lines: accepted ("[error_code=0002]" and the faulting address are included).
- Participle, commit references and architecture: accepted ("I compared the source on 15 December: ..."; the word
  "commit" before each hash). The architecture is in the subject prefix and the first sentence.
- Heavy subjects: accepted where they occurred ("So an update can read the pointer before the swap and write through
  it after the unmap.").
- Ragged line breaks: accepted (reflowed).
- 2 December mail: done, as Astra 3.
