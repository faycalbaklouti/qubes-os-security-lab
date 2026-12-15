# XEN-KITS-vcpu-time, answers to round 1

Author of the answers and the revised mail: Claude Opus 5.5 (the writer gate fell back from Claude Fable 5.2),
2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Fable 5.2 slot returned
nothing and counts as not done.

Facts rechecked at staging 217b999d4264. The unregistration goes through `map_guest_area()`
(common/domain.c:1857). It swaps pg and map under the domain lock (1916-1930) and unmaps and drops the reference
after unlocking (1960-1963). Its vcpu_info branch calls `force_update_vcpu_system_time()` after the unlock (1953).
The remote updaters are `do_vcpu_op()` (arch/x86/domain.c:1725) and `compat_vcpu_op()` (x86_64/domain.c:116).
`map_domain_page_global()` uses the directmap on release builds only below the directmap limit
(domain_page.c:300-305). Stable-4.18 is security supported until 2028-11-16. update_secondary_system_time() and
map_guest_area() are the same on stable-4.18 to 4.22. The race was in the public tracker from 2 December (26264db5),
first with a host-compromise claim withdrawn on 12 December (caf2f676). A list of Xen findings went to this address on
2 December at 14:08 UTC; the queue item asks the judge to confirm in the Sent folder that it named this race.

## Gemini 4 Carbon

Blocking:
1. Unmap function and callers: accepted (map_guest_area() swap and late unmap; compat_vcpu_op(); the vcpu_info case).
2. Run counts: accepted. 1 of 3 runs on e1b61f9f54f7 and 2 of 2 on fd1959f8f6f5. The crashing runs were pinned,
   and the unpinned run didn't fault.
3. Models used: accepted (tests by Claude Fable 5.2 and Claude Opus 5.5; review by the three valid critics).
4. Guest types, stable-4.18 and the directmap: accepted. The attacker is the kernel of an x86 guest, and only HVM
   ran. The stable range is 4.18 to 4.22. 60e544a8c58f and c2e285ea0e6d are cited with subjects. The directmap
   statement is limited to frames below its limit, with vmap() above it.

Non-blocking:
- 12 December link and first public date: accepted. The logs are copied unchanged into the folder, and the public
  paragraph gives 2 December, the withdrawal and the earlier mail.
- Fix trade-offs: the mail states the property and the one tested build. The critics disagree on the design (Carbon:
  leave the update to the vCPU; Neon: take the lock), so the choice stays with the maintainers.
- Spliced trace and zeroing step: accepted (`[...]` markers, the __update_vcpu_system_time frame; step 1 clears
  and checks the page).
- Width and line number: accepted.
- Modality: accepted ("would", "could", "I haven't shown that").
- Possessive: accepted ("the outer QEMU threads").
- Referent drift: accepted (map_guest_area() is the subject of the unmap sentences).
- Sentence length and meta-narration: accepted ("I ran the tests" removed; the long count sentence is split).

## Gemini 4 Neon

Blocking:
1. Wrong unmap function: accepted.
2. Compat entry point and third caller: accepted.
3. Run counts: accepted.
4. Guest type and directmap: accepted.
5. Release-build modality and scope: accepted. The release consequence is conditional and names Xen or another
   domain as the possible owner. The scope paragraph separates what ran (HVM guests, nested under KVM) from what
   was read (PV and PVH paths, the vcpu_info case, the directmap limit, staging, the stable branches).

Non-blocking:
- Width: accepted.
- Three tokens in one sentence: accepted (split).
- Possessives: accepted where they were on programs.
- Paragraph 3 person: accepted.
- Meta-framing in paragraph 2: accepted (it opens with the release-build mechanism).
- "The 32-bit guest": accepted (the reproducer says it runs as a 64-bit and as a 32-bit guest).
- Second fix suggestion: removed (see Carbon).
- Subject: accepted ("a remote time-area update races with its unregistration").
- Commit subjects: accepted.
- CHOICE (lock): noted. The report doesn't prescribe the design.

## GPT 6.3 Astra

Blocking:
1. Opening: accepted. The debug crash comes first, and release effects are inference with "I haven't shown that".
2. Denominator: accepted.
3. Unconditional directmap claim: accepted.

Non-blocking:
- Subject: partly accepted. It names the race rather than only the debug fault, because the report is about what
  release builds may do.
- "Debug builds aren't security supported": kept, plain.
- Framing and the pronoun: accepted.
- Invitation: accepted (removed).
- Tested and inspected revisions: accepted.
- Competing proposals: accepted (removed).
- "I ran the tests": accepted (removed).
- Models used: kept on one line.
