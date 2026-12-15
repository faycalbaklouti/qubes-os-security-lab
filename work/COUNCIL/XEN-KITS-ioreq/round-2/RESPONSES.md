# XEN-KITS-ioreq, answers to round 2

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4
Neon and Gemini 4 Carbon.

New evidence for round 3 is in `evidence-ioreq.md`, section "Added for round 3": the stable comparison, the
f6b6ae78679b commit message ("This is part of XSA-276"), the test flow after the rejected call on both builds, and
the exact SUPPORT.md sentence.

## Gemini 4 Carbon

Blocking:
1. Untried enable placed after the fixed build: accepted. The unmodified result paragraph now says the test
   destroyed the server without enabling it, that enabling wasn't tried there, and what hvm_remove_ioreq_gfn() would
   do from the code. The fix paragraph says that on the modified build the test enabled, disabled and destroyed the
   server with no change in the page count (PASS 2).

Non-blocking:
- Route, form and links: kept.
- "Without it, Xen refuses both calls.": accepted ("Xen accepts the operations involved only from the device model
  of the guest.").
- SUPPORT.md modifier: accepted ("excludes issues that affect only the stub domain itself or the guest it serves").
- Identifier density: accepted (the mapping sentence and the acquire sentence are split).
- Call-path order: accepted (prepare_ring_for_helper() first).
- Dangling participle and repeated scope: accepted ("I compared the source on 15 December: ..."; the scope
  paragraph is one sentence).
- Distant "This": accepted ("The rollback in ioreq_server_alloc_pages() differs from ...").

## Gemini 4 Neon

Blocking:
1. Misattributed enable sentences: accepted, as Carbon 1.

Non-blocking:
- Forward reference in line 8: accepted.
- SUPPORT.md paraphrase and heap term: accepted. The sentence uses SUPPORT.md's own scope, and "the Xen heap" stays
  as the plain term.
- Identifier density and the passive: accepted ("Xen frees the page while the p2m still maps it").
- Call-path order: accepted.
- Stable-4.18 and the participle: accepted. The range is now stable-4.17 to stable-4.22, with evidence.
- "commit" prefix, release placement and the pronoun: accepted.

## GPT 6.3 Astra

Blocking:
1. Stable range without evidence: accepted. The comparison is now in the evidence file and the proof README, and
   the range is stable-4.17 to stable-4.22.
2. "only" in the SUPPORT.md paraphrase: accepted ("For Linux device model stubdomains, SUPPORT.md excludes issues
   that affect only the stub domain itself or the guest it serves."). The reason for asking comes in the next
   sentence.

Non-blocking:
- Recipient and subject: kept.
- Repeated opener and forward reference: accepted ("The attacker needs control of the device model ...").
- Public status first: accepted (it now comes right after the opening paragraph).
- "From the code, this is the path.": accepted (deleted). The source references say where the analysis comes from,
  and the untried step is marked "From the code".
- Source references: kept.
- f6b6ae78679b attribution: accepted. The commit message ("This is part of XSA-276") is quoted in the evidence file.
- Verification and inline output: kept.
- "The build I tested": accepted ("In the build I ran, ..."). The follow-on prediction is kept but marked: it was
  moved to the unmodified result with "I didn't try" and "From the code", as Carbon and Neon asked. Two of three
  critics asked to keep it, and it says what a reviewer should check.
- "doesn't change it either": accepted ("doesn't change this rollback either").
- "All runs were nested under KVM.": accepted (removed from the scope paragraph; the opening says it).
- Models used: kept on one line.
