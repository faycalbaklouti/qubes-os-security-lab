# Body round 1 (prose, cut-only) responses, author Claude Opus 5.5

Result clean. All nine cuts are taken as written. The title had no cuts and is unchanged.

Changes after the cut, each with its reason:
- Restored "Ordinary mappings behave as before." at the end of the second paragraph. It is a required fact: the reader's question 5 asks whether ordinary mapped regions keep their behaviour, so a reviewer would want it stated, and FACTS.md has it.
- Changed one word: "The same code is in rust-vmm main." became "The same bug is in rust-vmm main." The reader's question 5 found "code" ambiguous between the bug and the fix. The fact (FACTS.md, Limits) is that the unfixed code is upstream.
  Reverted on 16 Dec after the pre-judge's hold and the orchestrator's decision (RESUBMIT-V3-rust-vmm/ORCHESTRATOR-DECISIONS.md, 09:42Z): the body now has the cut text's "The same code is in rust-vmm main." byte for byte. The only remaining change after the cut is the restored sentence above (plus the publisher's PROOF_URL permalink).

Reader answers:
- Q2, which backends use the mode: not stated in the text because no shipped Qubes OS 4.3.2 component uses it. The testing fold says why the PR stays a draft.
- Q6, the disclosure sentence: it always stays (standing rule).
- Q7, which real backend: none. The fold says so, and the live probe is the stand-in.

Style-check WARNs on the final body, kept with reason:
- lead/T1, the first sentence names `MmapXenFlags::GRANT | NO_ADVANCE_MAP`: the bug exists only in that mapping mode, and the package maintainer knows the flag. Rewording now would be more than a cut.
- W11, three method names in one sentence: these are the public methods whose behaviour changes for lazy memory. Callers have to find them, so they are named.
