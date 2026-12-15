BLOCKING: none

NON-BLOCKING:
- Title and scope (D3.3, W4, T7) | Keep as written. “Lowered” distinguishes the affected transition from the unaffected initial setup. Removing the variants limits the claim to the configuration actually tested. [ISSUES.md §3](../inputs/prose/ISSUES.md), [#10568](https://github.com/QubesOS/qubes-issues/issues/10568).
- Security grounds (D4.1, S1, T1) | Keep the opening. It identifies the attacker, what they control, the effect in dom0, the opt-in prerequisite and the tested release. Both stated effects appear in `run-stock-4.3.19.log:385–390`. [SECURITY-WRITING.md §§2–4](../inputs/prose/SECURITY-WRITING.md).
- Release, steps, Expected and Actual (D3.2, D3.5–6) | Keep the package version, numbered steps, observed control and three policy lines. The control establishes Expected without asserting an undocumented design rule. [#11086](https://github.com/QubesOS/qubes-issues/issues/11086), [#11042](https://github.com/QubesOS/qubes-issues/issues/11042), [#11414](https://github.com/QubesOS/qubes-issues/issues/11414).
- Attribution and workaround (W7, T7) | Keep both revised sentences. The [maintainer’s comment](https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918) describes limited permissions without prescribing the particular edit. The stock log at lines 451–458 supports the additional cleanup when the key is removed.
- Evidence placement (D3.1, D3.7) | Keep one visible example, one folded transcript and the pinned test record. The fold matches `ticket-steps.log` byte for byte. The linked README supports the `main` result and identifies the untested variants. Leave the implementation and additional cases to the companion PR. [ISSUES.md §4](../inputs/prose/ISSUES.md), [core-admin#825](https://github.com/QubesOS/qubes-core-admin/pull/825).
- Linguistic checks and disclosure (W1–W10, S1–S11, T1–T7) | No rewrite. The checker returned zero failures. “This” has a clear antecedent (W7), and “has the complete runs” describes the linked record (W3). The sole S6 warning concerns the required single-line model disclosure. Keep it and the closing disclosure. [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).

CHOICE: Keep the exact round 9 title and body. All four revisions resolve their respective points without introducing a new factual or linguistic objection.

VERDICT: ready
