BLOCKING: none

NON-BLOCKING:
- Test policy provenance (W7, S6, T7). The revised wording settles the round-four objection. The first fold and [proof index](../inputs/proof-index.md) identify a combined test policy, and the [proof page](../inputs/proof-page.md) distinguishes the offline check. “Which uses tags for the caller and the relay” has a distant antecedent. | Optional: “dom0 used a hand-written test policy combining rules from both Qubes Air policies. The test policy used tags for the caller and the relay.”
- Repository conventions. The four supplied norms files describe QubesOS projects, not slchris/qubes-salt-config. Their recommendations are useful editorial guidance, but they cannot establish this maintainer's preferences independently. | Keep the plain paragraphs and separate reports on the precedent cited in [PLAN.md](../inputs/PLAN.md), not as a mandatory repository convention.
- Title, opening and affected configurations (W1, W4, T1, T7). The distinction between observed effects, configuration requirements and default behavior belongs in the visible text. [SECURITY-WRITING.md, sections 2–4](../inputs/prose/SECURITY-WRITING.md). | Keep the revised scope and terminology. No additional claims.
- Evidence and omissions (S4, T7). The visible example, separate run folds, test limitations and linked proof distinguish observations from policy analysis. The omitted services and untested desktop behavior should remain outside the claims. [ISSUES.md, sections 4 and 7](../inputs/prose/ISSUES.md). | Keep that distinction. Do not describe the live run as a deployment of the rendered Salt policy.
- Closing question and disclosure (T4, T5). The question accurately describes a proposed contribution. The sole S6 warning concerns the required model attribution rather than explanatory prose. | Keep both. The proof permalink remains a publication prerequisite under [POSTING.md](../inputs/POSTING.md); its public availability has not been verified here.

CHOICE: Accept the revised description of the combined test policy. It resolves the factual objection without implying that the live run used the repository's rendered policy. The shorter two-sentence alternative improves readability but is optional.

VERDICT: ready
